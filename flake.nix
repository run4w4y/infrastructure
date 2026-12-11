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
    cf-access-shim = {
      url = "github:run4w4y/cf-access-shim";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    # Keep buh on its own flake.lock so Go 1.26+ and Rust 1.99 stay pinned
    # independently of this repository's nixpkgs pin.
    buh = {
      url = "github:run4w4y/buh";
    };
  };

  outputs = { self, nixpkgs, flake-utils, infisical-nix, cf-access-shim, buh }: flake-utils.lib.eachDefaultSystem (
    system:
    let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      infisical-cli = infisical-nix.packages.${system}.infisical-cli;
      cfAccessShim = cf-access-shim.packages.${system}.cf-access-shim;
      buhProvider = buh.packages.${system}.terraform-provider-buh;
      buhDsl = buh.packages.${system}.buh-dsl;
      hashicorp = pkgs.callPackage ./nix/hashicorp.nix {
        inherit cfAccessShim buhProvider;
      };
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
          hashicorp.nomad
          hashicorp.nomad-pack
          hashicorp.consul
          hashicorp.vault
          hashicorp.terraform
          terragrunt
          buhDsl
          jq
          ansible
          infisical-cli
          git-crypt
          unzip
          minio-client
          rclone
          cfAccessShim
        ];
      };
    }
  );
}
