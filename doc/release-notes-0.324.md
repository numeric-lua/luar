# Luar 0.324 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
adds two-argument float leaves to J4.

## Highlights

- **Float `x+y`, `x-y`, `x*y`.**  With no upvalues and both arguments
  float, the call is inlined: both slots are guarded as floats and the
  result uses FADD/FSUB/FMUL.  Mixed int/float arguments stay on the
  fallback.
- **Measured:** 1.5M calls run in **8.4 ms vs 31.6 ms** interpreted
  (~3.8x).
- **Coverage:** `tests/jit/249_float_two_arg.lua` covers all three forms,
  mutation and the mixed-type fallback; new benchmark
  `j4/call_leaf_float`.
- The integer CALL matrix, shared folds, three-argument paths, table
  roots/side traces, macOS JIT/ABI skips and release process remain.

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
make j4-gate
tools/upstream-check.sh
make release-check
make test-dist
```

Local results: **271 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks, the 14/14 benchmark gate
and the J4 CALL gate.

## Known limitations

- Float leaves require both arguments to be float; mixed int/float and
  three-argument float calls remain on the fallback.  `i+0.5` inside the
  loop still hits the separate ADDK limitation.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
