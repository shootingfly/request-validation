#!/usr/bin/env bash
set -euo pipefail

# Test an immutable committed snapshot in disposable official compiler containers.
repository_dir="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repository_dir"
revision="$(git rev-parse --verify "${1:-HEAD}^{commit}")"
case "$(uname -m)" in
  arm64|aarch64) default_platform=linux/arm64 ;;
  *) default_platform=linux/amd64 ;;
esac
platform="${VALIDATION_PLATFORM:-$default_platform}"
for image in 1.22.0-alpine 1.22.3-alpine 1.22.3; do
  printf 'Validating commit %s with Linux image %s on %s\n' "$revision" "$image" "$platform"
  docker pull --platform "$platform" "crystallang/crystal:$image"
  git archive "$revision" | docker run --rm -i --platform "$platform" \
    "crystallang/crystal:$image" sh -eu -c \
    'mkdir /work; cd /work; tar -xf -; crystal --version; cat /etc/os-release; make release-check'
done
