#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"
zig build || exit 1
echo "== default std debug io"
timeout 3 ./zig-out/bin/repro-default-debug-io
echo "exit:$?"
echo "== zio.debug_io"
timeout 3 ./zig-out/bin/repro-zio-debug-io
echo "exit:$?"
