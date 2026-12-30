#!/bin/bash
set -eu
root=$(realpath "${1:?missing target directory}")
cd "$(dirname "$0")"
if [[ -n ${CAMERA_SOURCE:-} ]]; then
    src=$CAMERA_SOURCE
else
    src=$(mktemp -d)
    trap 'rm -rf "$src"' EXIT
    tar -xzf prebuild/mqtt-camera.tar.gz -C "$src"
fi
DESTDIR="$root" "$src/install.sh"
