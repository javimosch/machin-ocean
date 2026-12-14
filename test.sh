#!/bin/sh
# Spectrum and foam parity with upstream's JavaScript (needs node and vendor/upstream).
set -e
cd "$(dirname "$0")"
[ -d vendor/upstream ] || git clone -q https://github.com/directed-games/directed-ocean vendor/upstream
git -C vendor/upstream checkout -q d667dafa296478fa00912642ff32e2e1ddb115b9
mkdir -p build
machin encode src/spectrum.src src/foam.src tests/parity_test.src > build/parity.mfl
machin build build/parity.mfl -o build/parity
timeout 25 build/parity > build/ours.txt
timeout 25 node tools/ref.js > build/ref.txt
node tools/compare.js build/ref.txt build/ours.txt
