#!/bin/bash
# Refresh the offline snapshot from matterjs-server's single source of truth.
set -eu
src=$(realpath "${1:?pass the path to matterjs-server/utils/mqtt-camera}")
cd "$(dirname "$0")"
tar -C "$src" --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
    -czf prebuild/mqtt-camera.tar.gz install.sh matter-camera-test.service matter-camera-test server.cjs app.js style.css index.html
