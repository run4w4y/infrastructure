{
  description = "deployment tools shell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    infisical-nix = {
      url = "git+ssh://git@github.com/run4w4y/infisical-nix.git";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
  };

  outputs = { self, nixpkgs, flake-utils, infisical-nix }: flake-utils.lib.eachDefaultSystem (
    system:
    let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      infisical-cli = infisical-nix.packages.${system}.infisical-cli;
      hashicorpCli = name: version: hash:
        if system != "x86_64-linux" then pkgs.${name}
        else pkgs.stdenvNoCC.mkDerivation {
        pname = name;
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
      nomadCli = hashicorpCli "nomad" "2.0.7" "sha256-TJuKCFDW/Zyq27qwmz5v34t3qnd3KVQ8cMYbhazKaME=";
      consulCli = hashicorpCli "consul" "2.0.4" "sha256-eigDOFCiT9QRciWTkxYl2LVIonZGw6twwTeep/0q9CM=";
      vaultCli = hashicorpCli "vault" "2.2.0" "sha256-BdeLCshCynxSL8KX35FSfNQ8FUIMTFwKlp1Ip7D/e20=";
    in
    with pkgs;
    {
      devShells.default = mkShell {
        venvDir = ".venv";
        packages = with pkgs;
          [ python311 ] ++
          (with pkgs.python311Packages; [
            pip
            venvShellHook
            netaddr
            jmespath
          ]);
        buildInputs = [
          nomadCli
          consulCli
          terraform
          terragrunt
          jq
          ansible
          vaultCli
          infisical-cli
          git-crypt
          unzip
          minio-client
          rclone
        ];
      };
    }
  );
}
