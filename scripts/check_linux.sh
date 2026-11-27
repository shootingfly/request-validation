#!/usr/bin/env bash
set -euo pipefail

# Test an immutable committed snapshot in disposable official compiler containers.
repository_dir="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repository_dir"
revision="$(git rev-parse --verify "${1:-HEAD}^{commit}")"
for version in 1.22.0 1.22.3; do
  printf 'Validating commit %s with Linux Crystal %s\n' "$revision" "$version"
  git archive "$revision" | docker run --rm -i --platform linux/amd64 \
    "crystallang/crystal:$version-alpine" sh -eu -c \
    'mkdir /work; cd /work; tar -xf -; crystal --version; cat /etc/os-release; make release-check'
done
