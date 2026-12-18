{
  description = "Minimal Hakyll and Tailwind development environment";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];
      perSystem =
        {
          lib,
          pkgs,
          ...
        }:
        let
          # Fixes the GHC; the package, the shell and HLS derive from it.
          haskellPkgs = pkgs.haskellPackages;

          # Only the Haskell sources; the site content is read at run time.
          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./haskell-foundation.cabal
              ./site.hs
              ./tools/social-crossposting
            ];
          };

          haskell-foundation = haskellPkgs.callCabal2nix "haskell-foundation" src { };
        in
        {
          packages.default = haskell-foundation;

          devShells.default = haskellPkgs.shellFor {
            packages = _: [ haskell-foundation ];

            nativeBuildInputs = [
              # Node; the same major version as CI (`node-version` in
              # .github/workflows/main.yml).
              pkgs.nodejs_24

              # Haskell. HLS must be built for the shell's GHC; cabal-install
              # works with any, and the top-level one is the cached,
              # executable-only build of `haskellPackages.cabal-install`.
              pkgs.cabal-install
              haskellPkgs.haskell-language-server

              # Screenshotting pages during design work.
              (pkgs.python3.withPackages (ps: [ ps.playwright ]))
            ];

            env = {
              PLAYWRIGHT_BROWSERS_PATH = "${pkgs.playwright-driver.browsers}";
              PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
            };
          };
        };
    };
}
