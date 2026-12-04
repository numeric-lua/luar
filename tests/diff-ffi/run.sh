#!/bin/sh
# tests/diff-ffi/run.sh -- run the same FFI scripts under LuaJIT and Luar and
# compare stdout and exit status.  This is the LuaJIT-compatibility guard for
# the FFI surface; the cases stick to Lua 5.1 syntax and to behaviour shared by
# supported LuaJIT releases, so version-specific quirks belong in luar's own
# unit tests rather than here.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
LUAR="$ROOT/src/luar"
LUAJIT=${LUAJIT:-luajit}
TMP="$ROOT/tests/tmp/diff-ffi"
mkdir -p "$TMP"

if ! command -v "$LUAJIT" >/dev/null 2>&1; then
  echo "diff-ffi: skip (no luajit on PATH)"
  exit 0
fi

if ! "$LUAR" -e 'os.exit(pcall(require, "ffi") and 0 or 1)' >/dev/null 2>&1; then
  echo "diff-ffi: skip (luar built without FFI)"
  exit 0
fi

# Compile the small C helper used by struct-by-value cases.  When no compiler
# is available the cases print a skip marker that both interpreters agree on.
HELPER_SRC="$ROOT/tests/diff-ffi/helper.c"
HELPER_SO="$TMP/helper.so"
DIFF_FFI_HELPER=""
if command -v cc >/dev/null 2>&1 && [ -f "$HELPER_SRC" ]; then
  if cc -shared -fPIC -O2 -o "$HELPER_SO" "$HELPER_SRC" 2>/dev/null; then
    DIFF_FFI_HELPER="$HELPER_SO"
  fi
fi
export DIFF_FFI_HELPER

failed=0
total=0
for f in "$ROOT"/tests/diff-ffi/cases/*.lua; do
  name=$(basename "$f" .lua)
  total=$((total + 1))
  set +e
  "$LUAJIT" "$f" >"$TMP/$name.luajit.out" 2>"$TMP/$name.luajit.err"
  luajit_rc=$?
  "$LUAR" "$f" >"$TMP/$name.luar.out" 2>"$TMP/$name.luar.err"
  luar_rc=$?
  set -e
  if [ "$luajit_rc" -ne "$luar_rc" ]; then
    echo "diff-ffi: FAIL $name: exit status $luajit_rc vs $luar_rc" >&2
    failed=$((failed + 1))
  elif ! cmp -s "$TMP/$name.luajit.out" "$TMP/$name.luar.out"; then
    echo "diff-ffi: FAIL $name: stdout differs" >&2
    diff -u "$TMP/$name.luajit.out" "$TMP/$name.luar.out" | head -20 >&2 || true
    failed=$((failed + 1))
  fi
done

if [ "$failed" -ne 0 ]; then
  echo "diff-ffi: $failed/$total case(s) differ from LuaJIT" >&2
  exit 1
fi
echo "diff-ffi: $total case(s) identical to LuaJIT"
