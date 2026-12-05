#!/usr/bin/env bash
# Build a portable archive: dist/starlane-<version>.tar.gz
set -euo pipefail
cd "$(dirname "$0")"
V=${1:-1.1}
mkdir -p dist
tar --transform 's,^\.,starlane,' --exclude=./dist --exclude=./.git --exclude=./.gitignore --exclude=./art/backdrop-1080p.png --exclude='*.pyc' --exclude=__pycache__ \
    -czf "dist/starlane-$V.tar.gz" .
echo "dist/starlane-$V.tar.gz ($(du -h "dist/starlane-$V.tar.gz" | cut -f1))"
