#!/usr/bin/env bash
# Move the hevy-cli pin in flake.nix to upstream main head and refresh hashes.
# Usage: ./update.sh [--dry-run] [--force]
set -euo pipefail
cd "$(dirname "$0")"

upstream_owner=RogerNavelsaker
upstream_repo=hevy-cli
dry_run=0
force=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=1 ;;
    --force) force=1 ;;
    *) echo "usage: $0 [--dry-run] [--force]" >&2; exit 2 ;;
  esac
done

old_rev=$(sed -nE 's/^ *rev = "([0-9a-f]{40})";/\1/p' flake.nix)
old_version=$(sed -nE 's/^ *version = "([^"]+)";/\1/p' flake.nix)
rev=$(git ls-remote "https://github.com/$upstream_owner/$upstream_repo.git" HEAD | cut -f1)
[[ $rev =~ ^[0-9a-f]{40}$ ]] || { echo "could not resolve upstream HEAD" >&2; exit 1; }
version=$(curl -fsSL "https://raw.githubusercontent.com/$upstream_owner/$upstream_repo/$rev/Cargo.toml" \
  | sed -nE '/^\[package\]/,/^\[/ s/^version = "([^"]+)"/\1/p' | head -1)
[[ -n $version ]] || { echo "could not read version from upstream Cargo.toml" >&2; exit 1; }

echo "pin:      $old_rev ($old_version)"
echo "upstream: $rev ($version)"
if [[ $rev == "$old_rev" && $force -eq 0 ]]; then
  echo "already up to date"
  exit 0
fi
if [[ $dry_run -eq 1 ]]; then
  echo "dry run: no files changed"
  exit 0
fi

fake="sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
src_hash=$(nix flake prefetch "github:$upstream_owner/$upstream_repo/$rev" --json | jq -r .hash)
sed -i -E \
  -e "s|^( *version = )\"[^\"]+\";|\1\"$version\";|" \
  -e "s|^( *rev = )\"[0-9a-f]{40}\";|\1\"$rev\";|" \
  -e "s|^( *hash = )\"[^\"]+\";|\1\"$src_hash\";|" \
  -e "s|^( *cargoHash = )\"[^\"]+\";|\1\"$fake\";|" flake.nix

# Build with a placeholder cargoHash; nix reports the real one.
log=$(nix build .#hevy-cli --no-link 2>&1 || true)
cargo_hash=$(grep -oE 'got: +sha256-[A-Za-z0-9+/]+=' <<<"$log" | head -1 | awk '{print $2}')
[[ -n $cargo_hash ]] || { echo "could not determine cargoHash:" >&2; tail -20 <<<"$log" >&2; exit 1; }
sed -i -E "s|^( *cargoHash = )\"[^\"]+\";|\1\"$cargo_hash\";|" flake.nix

echo "--- diff summary"
git --no-pager diff --stat -- flake.nix
git --no-pager diff -U0 -- flake.nix | grep -E '^[+-] ' || true
