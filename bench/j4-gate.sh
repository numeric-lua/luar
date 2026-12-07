#!/usr/bin/env sh
# bench/j4-gate.sh -- assert that the inlined J4 CALL families stay fast.
#
# Each selected benchmark is run once with the J4 trace and once with the
# interpreter (LUAR_BENCH_NOJIT=1).  The speedup must meet conservative
# thresholds; a missing row or a failed run fails the gate.  This is a
# complement to bench/gate.sh, which compares whole programs against stock
# Lua and LuaJIT.
set -eu
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd -- "$ROOT"

[ -x src/luar ] || { echo "j4-gate: src/luar is not built" >&2; exit 2; }

ROWS=${J4_GATE_ROWS:-"j4/call_leaf,j4/call_leaf_float,j4/call_leaf_float_arg,j4/table_float_k,j4/call_leaf_upval,j4/call_leaf_upval2,j4/call_leaf_upval2arg,j4/call_leaf_shared,j4/call_threearg,j4/call_threearg_upval,j4/call_threearg_2uv,j4/call_leaf_chain,j4/call_leaf_chain2"}
REPEAT=${REPEAT:-3}
OUT=${OUT:-tests/tmp/j4-gate}

mkdir -p tests/tmp
JIT_JSON=$OUT-jit.json
INT_JSON=$OUT-interp.json

REPEAT=$REPEAT ./src/luar bench/bench.lua "$ROWS" --json > "$JIT_JSON"
REPEAT=$REPEAT LUAR_BENCH_NOJIT=1 ./src/luar bench/bench.lua "$ROWS" --json > "$INT_JSON"

python3 - "$JIT_JSON" "$INT_JSON" <<'PY'
import json, sys
jit = {r["name"]: r for r in json.load(open(sys.argv[1]))["results"]}
interp = {r["name"]: r for r in json.load(open(sys.argv[2]))["results"]}
thresholds = {
    "j4/call_leaf": 2.0,
    "j4/call_leaf_float": 2.0,
    "j4/call_leaf_float_arg": 2.0,
    "j4/table_float_k": 1.2,
    "j4/call_leaf_upval": 2.0,
    "j4/call_leaf_upval2": 2.0,
    "j4/call_leaf_upval2arg": 2.0,
    "j4/call_leaf_shared": 3.0,
    "j4/call_threearg": 3.0,
    "j4/call_threearg_upval": 3.0,
    "j4/call_threearg_2uv": 3.0,
    "j4/call_leaf_chain": 3.0,
    "j4/call_leaf_chain2": 3.0,
}
bad = 0
for name, need in thresholds.items():
    a = jit.get(name)
    b = interp.get(name)
    if not a or a.get("status") != "ok" or not a.get("best_cpu"):
        print(f"j4-gate: FAIL {name}: no JIT result")
        bad += 1
    elif not b or b.get("status") != "ok" or not b.get("best_cpu"):
        print(f"j4-gate: FAIL {name}: no interpreter result")
        bad += 1
    else:
        ratio = b["best_cpu"] / a["best_cpu"]
        mark = "ok" if ratio >= need else "FAIL"
        print(f"j4-gate: {mark:4} {name:24} {ratio:5.2f}x (min {need:.1f}x)")
        if ratio < need:
            bad += 1
if bad:
    print(f"j4-gate: FAILED ({bad} row(s))", file=sys.stderr)
    sys.exit(1)
print("j4-gate: PASS")
PY
