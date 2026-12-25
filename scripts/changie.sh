#!/usr/bin/env bash
# changie (https://changie.dev), at the version and checksum written here, then run with the arguments given:
#   scripts/changie.sh batch auto      scripts/changie.sh latest      scripts/changie.sh merge
# The binary of the GitHub release is checked against the SHA-256 published in its checksums.txt and kept in
# ${CHANGIE_HOME:-~/.cache}/changie-<version>; a changie already on the PATH at this version is used as is.
# Linux and macOS, x64 and arm64, so that a session numbers a pull request from a local computer as from the cloud.
# Raising the version: take the four lines of the new release from its checksums.txt (Renovate cannot).
set -euo pipefail
export TZ=UTC   # the day of a version heading is the UTC day, as Check compares it (scripts/changes.py)
version=1.27.0
if command -v changie > /dev/null && [ "$(changie --version 2>/dev/null | awk '{print $NF}')" = "v$version" ]; then
  exec changie "$@"
fi
home=${CHANGIE_HOME:-$HOME/.cache}/changie-$version
if [ ! -x "$home/changie" ]; then
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) platform=linux_amd64 sum=c913a4147606a1a4e692ae232b99af5b8c539416f5110d7e94cff431d0b3d685 ;;
    Linux-aarch64 | Linux-arm64) platform=linux_arm64 sum=e736a97c92c387d84761c7595e19589c487dd655a15f68d4ff88b803c13ef33e ;;
    Darwin-x86_64) platform=darwin_amd64 sum=b2ccd31fa71c61e85b84ef2a27b67f4faf206fbc5c6df137512835459498f795 ;;
    Darwin-arm64) platform=darwin_arm64 sum=4cda4f60b7b84266ee746fdb3cf57979340d48ccbf29c41bc2c0843431135ec0 ;;
    *) echo "scripts/changie.sh: no pinned build for $(uname -s) $(uname -m); install changie v$version (https://changie.dev) on the PATH" >&2; exit 1 ;;
  esac
  tmp=$(mktemp -d)
  curl -fsSL --retry 3 -o "$tmp/changie.tar.gz" \
    "https://github.com/miniscruff/changie/releases/download/v$version/changie_${version}_$platform.tar.gz"
  if command -v sha256sum > /dev/null; then got=$(sha256sum "$tmp/changie.tar.gz"); else got=$(shasum -a 256 "$tmp/changie.tar.gz"); fi
  [ "${got%% *}" = "$sum" ] || { echo "scripts/changie.sh: checksum mismatch for changie $version $platform" >&2; exit 1; }
  tar -xzf "$tmp/changie.tar.gz" -C "$tmp" changie
  mkdir -p "$home"
  install -m 0755 "$tmp/changie" "$home/changie"
  rm -rf "$tmp"
fi
exec "$home/changie" "$@"
