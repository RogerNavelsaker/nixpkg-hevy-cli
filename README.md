# nixpkg-hevy-cli

Nix packaging for [`hevy-cli`](https://github.com/RogerNavelsaker/hevy-cli), a Rust CLI for the Hevy public REST API. Installs the `hevy` binary.

Built with `rustPlatform.buildRustPackage` from `fetchFromGitHub` at a pinned upstream commit (same conventions as `grist-cli` in `nixpkg-grist-cli`). Tests are not run in the Nix build (`doCheck = false`); upstream CI covers them.

## Pin

The pinned commit, source hash, `cargoHash`, and version (from upstream `Cargo.toml`) live in `flake.nix`.

## Usage

```sh
nix run github:RogerNavelsaker/nixpkg-hevy-cli -- --version
nix run github:RogerNavelsaker/nixpkg-hevy-cli -- api list
nix build github:RogerNavelsaker/nixpkg-hevy-cli
```

## Update

```sh
./update.sh --dry-run   # show pin vs upstream main head, change nothing
./update.sh             # move pin to upstream main head, refresh hashes, print diff
./update.sh --force     # refresh hashes even if the rev is unchanged
```

Idempotent: exits early when already at upstream head. Sync metadata is in `.nixpkg-sync.json` (kind `git-head`).

## Checks

`nix flake check` builds the package and runs `hevy --version` and `hevy api list` smoke checks (no network or credentials).
