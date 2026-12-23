#!/bin/sh
# Usage: tests/run.sh [path-to-luau]. Runs the probe against a simulated host.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
{
    cat "$here/mock.luau"
    echo 'local function start_script()'
    cat "$here/../ace_save_probe.luau"
    echo 'end'
    cat "$here/scenarios.luau"
} > "$out/all.luau"
"${1:-luau}" "$out/all.luau"
