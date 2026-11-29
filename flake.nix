{
  description = "Nix flake for Google Workspace CLI (gwscli)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      sources = builtins.fromJSON (builtins.readFile ./sources.json);
      supportedSystems = builtins.attrNames sources.platforms;
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      mkGwscli = pkgs:
        let
          inherit (pkgs.stdenv.hostPlatform) system;
          platformInfo = sources.platforms.${system} or (throw "gwscli: unsupported system ${system}");

          src = pkgs.fetchurl {
            inherit (platformInfo) url hash;
          };

          readme = pkgs.fetchurl {
            inherit (sources.assets.readme) url hash;
          };

          notices = pkgs.fetchurl {
            inherit (sources.assets.notices) url hash;
          };

          meta = with pkgs.lib; {
            description = "Google Workspace CLI (gwscli) - command-line access to Google Workspace services";
            homepage = "https://developers.google.com/workspace/guides/workspace-cli";
            mainProgram = "gwscli";
            platforms = supportedSystems;
            sourceProvenance = with sourceTypes; [ binaryNativeCode ];
          };

          unwrapped = pkgs.stdenvNoCC.mkDerivation {
            pname = "gwscli-unwrapped";
            inherit (sources) version;

            dontUnpack = true;

            installPhase = ''
              runHook preInstall
              install -Dm755 ${src} $out/bin/gwscli
              install -Dm644 ${readme} $out/share/doc/gwscli/README.md
              install -Dm644 ${notices} $out/share/doc/gwscli/NOTICES.txt
              runHook postInstall
            '';

            inherit meta;
          };
        in
        if pkgs.stdenv.hostPlatform.isLinux then
          pkgs.buildFHSEnv {
            pname = "gwscli";
            inherit (sources) version;
            targetPkgs = p: with p; [
              unwrapped
              cacert
              glib
              nss
              nspr
              xdg-utils
              zlib
            ];
            runScript = "${unwrapped}/bin/gwscli";
            extraInstallCommands = ''
              mkdir -p $out/share
              ln -s ${unwrapped}/share/doc $out/share/doc
            '';
            inherit meta;
          } // {
            inherit unwrapped;
          }
        else
          unwrapped // {
            inherit unwrapped;
          };
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          gwscli = mkGwscli pkgs;
        in
        {
          default = gwscli;
          inherit gwscli;
          gwscli-unwrapped = gwscli.unwrapped;
        }
      );

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/gwscli";
          meta = self.packages.${system}.default.meta;
        };
        gwscli = self.apps.${system}.default;
      });

      overlays.default = final: _prev: {
        gwscli = mkGwscli final;
      };

      nixosModules = {
        default = self.nixosModules.gwscli;
        gwscli = { config, lib, pkgs, ... }:
          let
            cfg = config.programs.gwscli;
          in
          {
            options.programs.gwscli = {
              enable = lib.mkEnableOption "Google Workspace CLI (gwscli)";

              package = lib.mkOption {
                type = lib.types.package;
                default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
                defaultText = lib.literalExpression "gwscli.packages.\${pkgs.stdenv.hostPlatform.system}.default";
                description = "The gwscli package to install.";
              };
            };

            config = lib.mkIf cfg.enable {
              environment.systemPackages = [ cfg.package ];
            };
          };
      };

      homeManagerModules = {
        default = self.homeManagerModules.gwscli;
        gwscli = { config, lib, pkgs, ... }:
          let
            cfg = config.programs.gwscli;
          in
          {
            options.programs.gwscli = {
              enable = lib.mkEnableOption "Google Workspace CLI (gwscli)";

              package = lib.mkOption {
                type = lib.types.package;
                default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
                defaultText = lib.literalExpression "gwscli.packages.\${pkgs.stdenv.hostPlatform.system}.default";
                description = "The gwscli package to install.";
              };
            };

            config = lib.mkIf cfg.enable {
              home.packages = [ cfg.package ];
            };
          };
      };
    };
}
