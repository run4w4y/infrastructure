{ pkgs, cfAccessShim, buhProvider ? null }:

let
  inherit (pkgs.stdenv.hostPlatform) system;

  fetchHashicorpCli = name: version: hash:
    if system != "x86_64-linux" then
      pkgs.${name}
    else
      pkgs.stdenvNoCC.mkDerivation {
        pname = "${name}-unwrapped";
        inherit version;

        src = pkgs.fetchurl {
          url = "https://releases.hashicorp.com/${name}/${version}/${name}_${version}_linux_amd64.zip";
          inherit hash;
        };

        dontUnpack = true;
        nativeBuildInputs = [ pkgs.unzip ];

        installPhase = ''
          runHook preInstall
          mkdir -p "$out/bin"
          unzip -p "$src" ${name} > "$out/bin/${name}"
          chmod 0755 "$out/bin/${name}"
          runHook postInstall
        '';
      };

  wrapWithCfAccessShim = name: addrVar: pkg:
    pkgs.writeShellScriptBin name ''
      addr="''${${addrVar}:-}"
      if [[ -z "''${CF_ACCESS_SHIM_DISABLE:-}" && -n "''${CF_ACCESS_CLIENT_ID:-}" && -n "''${CF_ACCESS_CLIENT_SECRET:-}" ]]; then
        case "$addr" in
          ""|http://127.0.0.1:*|http://localhost:*|http://\[::1\]:*) ;;
          *) exec ${cfAccessShim}/bin/cf-access-shim -- ${pkg}/bin/${name} "$@" ;;
        esac
      fi
      exec ${pkg}/bin/${name} "$@"
    '';

  mkTool = name: version: hash: addrVar:
    wrapWithCfAccessShim name addrVar (fetchHashicorpCli name version hash);

  terraformPlatform = {
    x86_64-linux = "linux_amd64";
    aarch64-linux = "linux_arm64";
    x86_64-darwin = "darwin_amd64";
    aarch64-darwin = "darwin_arm64";
  }.${system};

  terraformProviderMirror =
    if buhProvider == null then
      null
    else
      pkgs.runCommand "terraform-provider-mirror" { } ''
        dir="$out/${buhProvider.providerAddress}/${buhProvider.version}/${terraformPlatform}"
        mkdir -p "$dir"
        ln -s "${buhProvider}/bin/terraform-provider-buh" \
          "$dir/terraform-provider-buh_v${buhProvider.version}"
      '';

  mergeTerraformCliConfig = pkgs.writeScript "merge-terraform-cli-config.py" ''
    #!${pkgs.python3}/bin/python3
    import json
    import os
    import re
    import sys
    from pathlib import Path

    mirror_path = sys.argv[1]
    provider_addr = sys.argv[2]
    out_path = Path(sys.argv[3])
    home = Path(os.environ.get("HOME", ""))

    def hcl_str(value: str) -> str:
        return json.dumps(value)

    def inject_mirror(config_text: str) -> str:
        mirror_block = (
            "  filesystem_mirror {\n"
            f"    path    = {hcl_str(mirror_path)}\n"
            f"    include = [{hcl_str(provider_addr)}]\n"
            "  }\n"
        )
        m = re.search(r"\bprovider_installation\s*\{", config_text)
        if not m:
            addition = (
                "\nprovider_installation {\n"
                + mirror_block
                + "  direct {\n"
                + f"    exclude = [{hcl_str(provider_addr)}]\n"
                + "  }\n"
                + "}\n"
            )
            return config_text + addition

        # Find matching closing brace for provider_installation { ... }.
        start_brace = m.end() - 1
        depth = 0
        end_brace = None
        in_str = False
        escaped = False
        in_comment = False
        for i in range(start_brace, len(config_text)):
            ch = config_text[i]
            if in_comment:
                if ch == "\n":
                    in_comment = False
                continue
            if in_str:
                if escaped:
                    escaped = False
                elif ch == "\\":
                    escaped = True
                elif ch == '"':
                    in_str = False
                continue
            if ch == "#" or (ch == "/" and i + 1 < len(config_text) and config_text[i + 1] == "/"):
                in_comment = True
                continue
            if ch == '"':
                in_str = True
                continue
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    end_brace = i
                    break

        if end_brace is None:
            return config_text

        inner = config_text[start_brace + 1 : end_brace]

        # Ensure every network_mirror / direct block excludes the local provider
        # so Terraform resolves it exclusively from filesystem_mirror.
        def exclude_in_block(block_match: re.Match) -> str:
            header = block_match.group(1)
            body = block_match.group(2)
            if provider_addr in body:
                return block_match.group(0)
            excl_re = re.compile(r"(\bexclude\s*=\s*\[)([^\]]*)(\])", re.S)
            if excl_re.search(body):
                def append_item(em: re.Match) -> str:
                    existing = em.group(2).strip()
                    sep = ", " if existing and not existing.endswith(",") else (" " if existing else "")
                    return f"{em.group(1)}{em.group(2).rstrip()}{sep}{hcl_str(provider_addr)}{em.group(3)}"
                body = excl_re.sub(append_item, body, count=1)
            else:
                body = f"\n    exclude = [{hcl_str(provider_addr)}]{body}"
            return f"{header}{body}}}"

        inner = re.sub(
            r"(\b(?:network_mirror|direct)\s*\{)([^{}]*)\}",
            exclude_in_block,
            inner,
        )

        new_inner = "\n" + mirror_block + inner
        return config_text[: start_brace + 1] + new_inner + config_text[end_brace:]

    parts = []
    rc_file = home / ".terraformrc"
    rc_text = rc_file.read_text() if rc_file.is_file() else ""
    parts.append(inject_mirror(rc_text).rstrip())

    # Preserve credentials from ~/.terraform.d/credentials.tfrc.json because
    # Terraform skips the CLI config directory when TF_CLI_CONFIG_FILE is set.
    cred_file = home / ".terraform.d" / "credentials.tfrc.json"
    if cred_file.is_file():
        try:
            creds = json.loads(cred_file.read_text()).get("credentials", {})
        except Exception:
            creds = {}
        for host, entry in creds.items():
            token = entry.get("token") if isinstance(entry, dict) else None
            if token:
                parts.append(
                    f"\ncredentials {hcl_str(host)} {{\n"
                    f"  token = {hcl_str(token)}\n"
                    f"}}\n"
                )

    out_path.write_text("\n".join(parts) + "\n")
  '';

  terraformWrapped =
    if terraformProviderMirror == null then
      pkgs.terraform
    else
      pkgs.writeShellScriptBin "terraform" ''
        set -euo pipefail
        if [[ -n "''${TF_CLI_CONFIG_FILE:-}" ]]; then
          exec ${pkgs.terraform}/bin/terraform "$@"
        fi
        case "''${1:-}" in
          login|logout)
            exec ${pkgs.terraform}/bin/terraform "$@"
            ;;
        esac
        runtime_dir="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}"
        tmp="$(mktemp "$runtime_dir/terraform-cli-config.XXXXXX.tfrc")"
        chmod 0600 "$tmp"
        trap 'rm -f "$tmp"' EXIT
        ${mergeTerraformCliConfig} "${terraformProviderMirror}" "${buhProvider.providerAddress}" "$tmp"
        status=0
        TF_CLI_CONFIG_FILE="$tmp" ${pkgs.terraform}/bin/terraform "$@" || status=$?
        exit "$status"
      '';
in
{
  nomad = mkTool "nomad" "2.0.7" "sha256-TJuKCFDW/Zyq27qwmz5v34t3qnd3KVQ8cMYbhazKaME=" "NOMAD_ADDR";
  nomad-pack = mkTool "nomad-pack" "0.4.2" "sha256-WDmRSaKzlE0XKU+1yYswzQL8n9H41SdXE749vFNFv7Q=" "NOMAD_ADDR";
  consul = mkTool "consul" "2.0.4" "sha256-eigDOFCiT9QRciWTkxYl2LVIonZGw6twwTeep/0q9CM=" "CONSUL_HTTP_ADDR";
  vault = mkTool "vault" "2.2.0" "sha256-BdeLCshCynxSL8KX35FSfNQ8FUIMTFwKlp1Ip7D/e20=" "VAULT_ADDR";
  terraform = terraformWrapped;
  inherit terraformProviderMirror;
}
