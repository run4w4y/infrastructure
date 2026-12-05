{ pkgs, cfAccessShim }:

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
in
{
  nomad = mkTool "nomad" "2.0.7" "sha256-TJuKCFDW/Zyq27qwmz5v34t3qnd3KVQ8cMYbhazKaME=" "NOMAD_ADDR";
  nomad-pack = mkTool "nomad-pack" "0.4.2" "sha256-WDmRSaKzlE0XKU+1yYswzQL8n9H41SdXE749vFNFv7Q=" "NOMAD_ADDR";
  consul = mkTool "consul" "2.0.4" "sha256-eigDOFCiT9QRciWTkxYl2LVIonZGw6twwTeep/0q9CM=" "CONSUL_HTTP_ADDR";
  vault = mkTool "vault" "2.2.0" "sha256-BdeLCshCynxSL8KX35FSfNQ8FUIMTFwKlp1Ip7D/e20=" "VAULT_ADDR";
}
