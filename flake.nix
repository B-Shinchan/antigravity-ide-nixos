{
  description = "Nix Flake packaging the official Google Antigravity IDE — VS Code-based editor with tab autocompletion, natural-language commands, and a context-aware configurable AI agent";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      nixpkgsFor = forAllSystems (
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ self.overlays.default ];
        }
      );
    in
    {
      overlays.default = final: prev: {
        antigravity-ide = final.callPackage ./pkgs/antigravity-ide { };
      };

      packages = forAllSystems (system: {
        default = nixpkgsFor.${system}.antigravity-ide;
        antigravity-ide = nixpkgsFor.${system}.antigravity-ide;
      });

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.antigravity-ide}/bin/antigravity-ide";
          meta = {
            description = "Google Antigravity IDE";
          };
        };
      });

      checks = forAllSystems (system: {
        updater = nixpkgsFor.${system}.runCommand "updater-tests" {
          nativeBuildInputs = [ nixpkgsFor.${system}.python3 ];
        } ''
          cp -r ${./tests} ./tests
          cp -r ${./scripts} ./scripts
          cp -r ${./pkgs} ./pkgs
          python3 -m unittest discover -s tests -v
          touch $out
        '';
      });

      nixosModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.antigravity-ide;
        in
        {
          options.programs.antigravity-ide = {
            enable = lib.mkEnableOption "Google Antigravity IDE";
            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-ide;
              defaultText = lib.literalExpression "inputs.antigravity-ide-nixos.packages.\${pkgs.stdenv.hostPlatform.system}.antigravity-ide";
              description = "The Google Antigravity IDE package to install.";
            };
          };

          config = lib.mkIf cfg.enable {
            environment.systemPackages = [ cfg.package ];
          };
        };

      homeManagerModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.antigravity-ide;
        in
        {
          options.programs.antigravity-ide = {
            enable = lib.mkEnableOption "Google Antigravity IDE";
            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-ide;
              defaultText = lib.literalExpression "inputs.antigravity-ide-nixos.packages.\${pkgs.stdenv.hostPlatform.system}.antigravity-ide";
              description = "The Google Antigravity IDE package to install.";
            };
          };

          config = lib.mkIf cfg.enable {
            home.packages = [ cfg.package ];
          };
        };
    };
}
