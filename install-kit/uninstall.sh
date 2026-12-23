#!/usr/bin/env bash
# Remove only an installation created by the local SpannerCG installer.
set -euo pipefail

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  printf 'Usage: %s ABSOLUTE_INSTALL_DIRECTORY [--yes|--dry-run]\n' "$0" >&2
  exit 2
fi
case "$1" in /*) ;; *) printf 'Install directory must be an absolute path.\n' >&2; exit 2;; esac
mode=${2:-}
case "$mode" in ''|--yes|--dry-run) ;; *) printf 'Unknown option: %s\n' "$mode" >&2; exit 2;; esac
requested=${1%/}
if [ -z "$requested" ] || [ -L "$requested" ] || [ ! -d "$requested" ]; then
  printf 'Installation directory is missing, invalid, or a symbolic link: %s\n' "$1" >&2
  exit 1
fi
root=$(realpath -e -- "$requested")
if [ "$root" = / ] || [ "$root" = "$(realpath -e -- "$HOME")" ]; then
  printf 'Refusing to remove a filesystem root or home directory.\n' >&2
  exit 1
fi

marker="$root/.spannercg-local-install"
if [ -f "$marker" ] && [ ! -L "$marker" ]; then
  if [ "$(cat -- "$marker")" != "spannercg-local-v1:$root" ]; then
    printf 'Installation marker does not match this directory: %s\n' "$root" >&2
    exit 1
  fi
else
  # Recognize older clone-based installations using their actual wrapper and Git origin.
  kit=$(cd -- "$(dirname -- "$0")" && pwd -P)
  matches_known_wrapper() {
    # Retain recognition of the previous wrapper with a fixed bubblewrap path.
    local legacy_wrapper_sha256='1ef6ae2f6ff16d9018db43fc38ef39df58bc24ea1f9b4fc05726fc4c7074a0fb'
    cmp -s -- "$kit/spannercg-local" "$root/spannercg-local" ||
      [ "$(sha256sum -- "$root/spannercg-local" | cut -d ' ' -f 1)" = "$legacy_wrapper_sha256" ]
  }
  if [ ! -f "$kit/spannercg-local" ] || [ ! -f "$root/spannercg-local" ] ||
     [ ! -f "$root/upstream-revision" ] || [ ! -f "$root/node-path" ] ||
     [ ! -f "$root/clj-kondo-path" ] ||
     ! matches_known_wrapper ||
     [ "$(git -C "$root/source" config --local --get remote.origin.url 2>/dev/null)" != 'https://github.com/cloudspannerecosystem/spannercg.git' ]; then
    printf 'Directory is not a recognized local SpannerCG installation: %s\n' "$root" >&2
    exit 1
  fi
fi

# Refuse a shared directory containing other top-level files.
shopt -s dotglob nullglob
for entry in "$root"/*; do
  case "${entry##*/}" in
    .spannercg-local-install|LICENSE|source|home|npm-cache|node-path|clj-kondo-path|bwrap-path|upstream-revision|spannercg-local|uninstall.sh) ;;
    *) printf 'Unexpected item in installation directory: %s. Move it before uninstalling.\n' "$entry" >&2; exit 1;;
  esac
done

printf 'Installation directory to remove: %s\n' "$root"
printf 'This removes the cloned source, dependencies, local configuration and build. Project indexes and agent configuration are retained.\n'
if [ "$mode" = --dry-run ]; then exit 0; fi
if [ "$mode" != --yes ]; then
  printf 'Type yes to uninstall: '
  IFS= read -r answer
  if [ "$answer" != yes ]; then printf 'Uninstall cancelled.\n'; exit 1; fi
fi
# A running MCP server should be stopped by the user before uninstall.
rm -rf --one-file-system -- "$root"
if [ -e "$root" ]; then printf 'Could not remove the entire installation: %s\n' "$root" >&2; exit 1; fi
printf 'Uninstalled. Remove the MCP registration and skill manually if no longer needed.\n'
