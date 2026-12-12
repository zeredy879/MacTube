#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source Scripts/Toolchain.sh
swiftc "${opts[@]}" -DSNAPSHOT -target "$(uname -m)-apple-macosx14.0" Sources/MacTube/*.swift Tests/Checks.swift -o "$build/checks"
"$build/checks"
