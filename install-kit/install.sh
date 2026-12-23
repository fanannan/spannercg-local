#!/usr/bin/env bash
set -euo pipefail
if [ "${1:-}" = --uninstall ]; then
  shift
  kit=$(cd -- "$(dirname -- "$0")" && pwd -P)
  exec "$kit/uninstall.sh" "$@"
fi
if [ "$#" -ne 1 ]; then printf 'Usage: %s ABSOLUTE_INSTALL_DIRECTORY (or --uninstall ABSOLUTE_INSTALL_DIRECTORY [--yes|--dry-run])\n' "$0" >&2; exit 2; fi
case "$1" in /*) ;; *) printf 'Install directory must be an absolute path.\n' >&2; exit 2;; esac
if [ -e "$1" ]; then printf 'Install directory already exists: %s\n' "$1" >&2; exit 2; fi
kit=$(cd -- "$(dirname -- "$0")" && pwd -P)
node=$(command -v node) || { printf 'Node.js is required.\n' >&2; exit 1; }
command -v git >/dev/null || { printf 'git was not found in PATH. Install git and retry.\n' >&2; exit 1; }
git --version >/dev/null || { printf 'git could not start. Fix the git installation and retry.\n' >&2; exit 1; }
[ -s "$kit/UPSTREAM-LICENSE" ] || { printf 'Upstream license is missing: %s/UPSTREAM-LICENSE.\n' "$kit" >&2; exit 1; }
license="$kit/../LICENSE"
[ -s "$license" ] || { printf 'License is missing: %s. Clone or extract the entire repository and retry.\n' "$license" >&2; exit 1; }
[ -s "$kit/spannercg-local.patch" ] || { printf 'Patch is missing or empty: %s/spannercg-local.patch\n' "$kit" >&2; exit 1; }
command -v npm >/dev/null || { printf 'npm was not found in PATH. Install npm and retry.\n' >&2; exit 1; }
npm --version >/dev/null || { printf 'npm could not start. Fix the npm installation and retry.\n' >&2; exit 1; }
bwrap_path=$(command -v bwrap) || { printf 'bubblewrap (bwrap) was not found in PATH. Install it and retry.\n' >&2; exit 1; }
bwrap_path=$(readlink -f -- "$bwrap_path") || { printf 'Cannot resolve the bubblewrap executable path.\n' >&2; exit 1; }
[ -x "$bwrap_path" ] && "$bwrap_path" --version >/dev/null || { printf 'bubblewrap could not start: %s\n' "$bwrap_path" >&2; exit 1; }
clj_kondo=$(command -v clj-kondo) || { printf 'clj-kondo was not found in PATH. Install it and retry.\n' >&2; exit 1; }
clj_kondo=$(readlink -f -- "$clj_kondo") || { printf 'Cannot resolve the clj-kondo executable path.\n' >&2; exit 1; }
[ -x "$clj_kondo" ] && "$clj_kondo" --version >/dev/null || { printf 'clj-kondo is not executable: %s\n' "$clj_kondo" >&2; exit 1; }
"$node" -e "const [a,b]=process.versions.node.split('.').map(Number);if (!(a>=24 || (a===22 && b>=16))) { console.error('Node.js ^22.16.0 or >=24 is required'); process.exit(1) }"
"$bwrap_path" --die-with-parent --unshare-net --bind / / --dev /dev --proc /proc /bin/true || { printf 'Network namespace isolation is unavailable. Enable bubblewrap/user namespaces.\n' >&2; exit 1; }
mkdir -p -- "$(dirname -- "$1")"
mkdir -- "$1"
root=$(cd -- "$1" && pwd -P)
printf 'spannercg-local-v1:%s\n' "$root" > "$root/.spannercg-local-install"
cp -- "$license" "$root/LICENSE"
cp -- "$kit/uninstall.sh" "$root/uninstall.sh"
chmod 755 "$root/uninstall.sh"
git clone --no-checkout -- https://github.com/cloudspannerecosystem/spannercg.git "$root/source"
git -C "$root/source" checkout --detach origin/HEAD
upstream_revision=$(git -C "$root/source" rev-parse HEAD)
printf '%s\n' "$upstream_revision" > "$root/upstream-revision"
if ! cmp -s -- "$kit/UPSTREAM-LICENSE" "$root/source/LICENSE"; then
  printf 'Upstream LICENSE differs at revision %s. Installation stopped; review the upstream license and update the distribution notices before retrying.\n' "$upstream_revision" >&2
  exit 1
fi
if ! git -C "$root/source" apply --check "$kit/spannercg-local.patch"; then
  printf 'Cannot apply the local patch to upstream revision %s. Installation stopped; update and test the patch before retrying.\n' "$upstream_revision" >&2
  exit 1
fi
if ! git -C "$root/source" apply "$kit/spannercg-local.patch"; then
  printf 'Failed to apply the local patch to upstream revision %s. Installation stopped.\n' "$upstream_revision" >&2
  exit 1
fi
cd -- "$root/source"
npm_config_cache="$root/npm-cache" npm ci
npm run build
npm test -- --run __tests__/clojure-integration.test.ts __tests__/mcp-unindexed.test.ts --minWorkers=1 --maxWorkers=2
mkdir -p -- "$root/home/.config"
printf '%s\n' "$node" > "$root/node-path"
printf '%s\n' "$clj_kondo" > "$root/clj-kondo-path"
printf '%s\n' "$bwrap_path" > "$root/bwrap-path"
cp -- "$kit/spannercg-local" "$root/spannercg-local"
chmod 755 "$root/spannercg-local"
printf 'Installed at %s\nReview %s/../README.md (English) or %s/../README.jp.md (Japanese) to configure MCP and agent instructions.\n' "$root" "$kit" "$kit"
