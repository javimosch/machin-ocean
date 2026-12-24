#!/bin/sh
# usage: bake/test.sh [path to ocean-bake]
set -e
cd "$(dirname "$0")/.."
B=${1:-./ocean-bake}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail(){ echo "ocean-bake: $1"; exit 1; }
$B loop --out $T/a --res 64 --frames 8 > $T/a.json || fail "bake"
$B loop --out $T/b --res 64 --frames 8 > /dev/null
cmp -s $T/a/normals.png $T/b/normals.png || fail "not deterministic"
$B loop --out $T/c --res 64 --frames 4 --wind 0 > $T/c.json
grep -q '"slope_rms":0[,}]\|"slope_rms":0\.0[,}]' $T/c.json || fail "no wind should be flat: $(cat $T/c.json)"
rc=0; $B loop --out $T/d --res 100 >/dev/null || rc=$?; [ $rc -eq 85 ] || fail "res: $rc"
rc=0; $B loop --wat 1 >/dev/null || rc=$?; [ $rc -eq 80 ] || fail "unknown flag: $rc"
echo "ok"
