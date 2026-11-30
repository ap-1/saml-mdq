{
  description = "SAML MDQ Client";

  outputs =
    { self, ... }@args:
    let
      inputs = (import ./.tack) { overrides = args.tackOverrides or { }; };
      inherit (inputs) nixpkgs treefmt-nix;
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      forSystems =
        f:
        lib.genAttrs systems (
          system:
          f rec {
            inherit system lib;
            pkgs = nixpkgs.legacyPackages.${system};
            treefmt = treefmt-nix.lib.evalModule pkgs {
              programs.rustfmt.enable = true;
              programs.nixfmt.enable = true;
              programs.deadnix.enable = true;
              programs.statix.enable = true;
              settings.global.excludes = [ ".tack/default.nix" ];
            };
          }
        );
    in
    {
      devShells = forSystems (
        { pkgs, treefmt, ... }:
        {
          default = pkgs.mkShell {
            nativeBuildInputs = with pkgs; [
              cargo
              rustc
              clippy
              rustfmt
              rust-analyzer
              pkg-config
              openssl
              libxml2
              xmlsec
              libtool # provides libltdl, required by xmlsec at link time
              rustPlatform.bindgenHook
              treefmt.config.build.wrapper
            ];
          };
        }
      );

      formatter = forSystems ({ treefmt, ... }: treefmt.config.build.wrapper);

      checks = forSystems (
        { treefmt, ... }:
        {
          formatting = treefmt.config.build.check self;
        }
      );
    };
}
