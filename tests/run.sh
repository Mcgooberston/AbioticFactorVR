#!/bin/sh
# Checks to run before a release, from the repository root:  sh tests/run.sh
# 1. every Lua file of the mod compiles (Lua 5.4, as UEVR and UE4SS use)
# 2. the tests pass
set -e
cd "$(dirname "$0")/.."
LUAC=$(command -v luac5.4 || command -v luac)
LUA=$(command -v lua5.4 || command -v lua)
find profile -name '*.lua' | while read -r f; do "$LUAC" -p "$f"; done
echo "all Lua files compile"
for t in tests/test_*.lua; do "$LUA" "$t"; done
echo "ALL CHECKS PASSED"
