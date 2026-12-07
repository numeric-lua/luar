# Luar 0.311 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the J4 leaf-call inliner to three-argument integer leaves.

## Highlights

- **Three-argument leaves.**  J4 accepts `function (x, y, z) return x+y+z end`,
  `x*y+z` and `x+y-z`, with two chained arithmetic ops over the parameters
  and no upvalues.  The first op writes the result slot from x and y; the
  second combines that temp with z.  Arguments are already guarded as
  integers by the CALL path, so no extra scratch slot is needed.
- **Measured:** 1.5M calls of `x+y+z` run in **6.2 ms vs 34.5 ms**
  interpreted (~5.5x) on the development host.
- **Coverage:** `tests/jit/230_three_arg_ir.lua` checks the three forms
  and native trace execution; new benchmark `j4/call_threearg`.
- All previous affine/upvalue paths, macOS JIT/ABI skips, numeric
  `version_num` release-check and release-workflow ownership remain.

## Verification

```sh
make test
make WITH_FFI=1 test
make JIT=0 WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-shared
tests/upstream/run.sh --jobs 4
make WITH_FFI=1 test-asan
make bench-gate
tools/upstream-check.sh
make release-check
make test-dist
```

Local results: **252 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- Three-argument inlining is limited to integer parameters and the exact
  two-op forms above; no upvalues, branches, nested calls or float
  arguments.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
