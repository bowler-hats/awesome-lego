#!/usr/bin/env bash
# changie (https://changie.dev), at the version and checksum written here, then run with the arguments given:
#   scripts/changie.sh batch auto      scripts/changie.sh latest      scripts/changie.sh merge
# The binary of the GitHub release is checked against the SHA-256 published in its checksums.txt and kept in
# ${CHANGIE_HOME:-~/.cache}/changie-<version>; a changie already on the PATH at this version is used as is.
# Raising the version: take the new release's line for linux_amd64 from its checksums.txt (Renovate cannot).
set -euo pipefail
export TZ=UTC   # the day of a version heading is the UTC day, as Check compares it (scripts/changes.py)
version=1.27.0
sum=c913a4147606a1a4e692ae232b99af5b8c539416f5110d7e94cff431d0b3d685   # changie_1.27.0_linux_amd64.tar.gz
if command -v changie > /dev/null && [ "$(changie --version 2>/dev/null | awk '{print $NF}')" = "v$version" ]; then
  exec changie "$@"
fi
home=${CHANGIE_HOME:-$HOME/.cache}/changie-$version
if [ ! -x "$home/changie" ]; then
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) ;;
    *) echo "scripts/changie.sh: only linux amd64 is pinned here; install changie v$version (https://changie.dev) on the PATH" >&2; exit 1 ;;
  esac
  tmp=$(mktemp -d)
  curl -fsSL --retry 3 -o "$tmp/changie.tar.gz" \
    "https://github.com/miniscruff/changie/releases/download/v$version/changie_${version}_linux_amd64.tar.gz"
  echo "$sum  $tmp/changie.tar.gz" | sha256sum -c --quiet -
  tar -xzf "$tmp/changie.tar.gz" -C "$tmp" changie
  mkdir -p "$home"
  install -m 0755 "$tmp/changie" "$home/changie"
  rm -rf "$tmp"
fi
exec "$home/changie" "$@"
