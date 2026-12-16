{
  description = "hevy-cli: Rust CLI for the Hevy public REST API";
  nixConfig = {
    extra-substituters = [ "https://cache.nixos.org" "https://rogernavelsaker.cachix.org" ];
    extra-trusted-public-keys = [ "rogernavelsaker.cachix.org-1:n1DtzMNhA9Rz4Kg3xlXOi/KceULu8VrMbs9WXyMFQNQ=" ];
  };
  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      packagesFor = system:
        let
          pkgs = import nixpkgs { inherit system; };
          # update.sh rewrites the rev/hash/cargoHash/version values below.
          hevy-cli = pkgs.rustPlatform.buildRustPackage {
            pname = "hevy-cli";
            version = "0.1.0";
            src = pkgs.fetchFromGitHub {
              owner = "RogerNavelsaker";
              repo = "hevy-cli";
              rev = "9151a2066a4038e6500e287b2796c7d76dbf4370";
              hash = "sha256-r6eQyRDYYZqYcicn2+cezxJ6p1lzAh1mqwFs+FIY+ys=";
            };
            cargoHash = "sha256-dF9KLvKHjoyOlxqnuSvYvJ6a46cw/eYSZptPMqjbyV8=";
            # aws-lc-sys (via rustls) must build bundled AWS-LC, not a system one.
            nativeBuildInputs = [ pkgs.cmake ];
            dontUseCmakeConfigure = true;
            preBuild = "unset AWS_LC_SYS_USE_SYSTEM";
            # Tests need a keyring/HTTP fixtures; upstream hevy-cli CI runs cargo test.
            doCheck = false;
            meta = {
              description = "Rust CLI for the Hevy public REST API (API-key and OAuth profiles)";
              license = with pkgs.lib.licenses; [ mit asl20 ];
              mainProgram = "hevy";
            };
          };
        in { inherit hevy-cli; };
    in {
      packages = forAllSystems (system:
        let p = packagesFor system; in p // { default = p.hevy-cli; });
      apps = forAllSystems (system: {
        default = { type = "app"; program = "${(packagesFor system).hevy-cli}/bin/hevy"; };
      });
      checks = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          hevy = (packagesFor system).hevy-cli;
        in {
          inherit hevy;
          smoke = pkgs.runCommand "hevy-cli-smoke" { } ''
            export HOME=$TMPDIR
            ${hevy}/bin/hevy --version | grep -F ${hevy.version}
            ${hevy}/bin/hevy api list | grep -q .
            touch $out
          '';
        });
    };
}
