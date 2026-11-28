#!/usr/bin/env sh
#---------------------------------------------------------------------
# bench/gate.sh -- reproducible performance gate for a release.
#
# Runs the curated corpus under stock Lua, Luar and LuaJIT (one fresh
# process per benchmark, the same method as bench/compare.sh), then
# applies the thresholds in bench/bench.lua.  Exits non-zero when a
# benchmark is missing or slower than its limit.
#
# The build configuration is taken from src/.ffi and src/.jit, so the
# gate never silently switches an FFI-enabled tree to WITH_FFI=0.
#
# Environment:
#   FILTER   benchmark selection (default: the curated gate set)
#   REPEAT   timed samples per pass (default: 5)
#   PASSES   pooled passes (default: 2)
#   OUT      Markdown report (default: tests/tmp/bench-gate.md)
#   WITH_FFI / WITH_JIT  override the build stamps
#
# Examples:
#   make bench-gate
#   REPEAT=7 PASSES=3 ./bench/gate.sh
#   FILTER=all ./bench/gate.sh          # report everything, gate the set
#---------------------------------------------------------------------
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)

DEFAULT_FILTER="numeric/int_sum,numeric/float_loop,numeric/square_sum"
DEFAULT_FILTER="$DEFAULT_FILTER,numeric/while_sum,numeric/float_sum"
DEFAULT_FILTER="$DEFAULT_FILTER,numeric/float_div,numeric/mandel,numeric/fib"
DEFAULT_FILTER="$DEFAULT_FILTER,table/array,table/hash,string/format"
DEFAULT_FILTER="$DEFAULT_FILTER,object/method,object/metatable"
DEFAULT_FILTER="$DEFAULT_FILTER,coroutine/ping_pong"

FILTER=${FILTER:-$DEFAULT_FILTER}
REPEAT=${REPEAT:-5}
PASSES=${PASSES:-2}
OUT=${OUT:-$ROOT/tests/tmp/bench-gate.md}

export GATE=1 FILTER REPEAT PASSES OUT
exec "$ROOT/bench/compare.sh"
