# Luar 0.312 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the J4 leaf-call inliner to three-argument leaves with one captured
numeric upvalue.

## Highlights

- **Three-argument upvalue leaves.**  J4 accepts `x*k+y+z`, `x+y*k+z` and
  `x+y+z*k` with one captured integer or float upvalue.  The first two
  shapes load k into the result slot and add y/z; the third computes x+y
  first, loads k into the dead x slot, and restores the closure into the
  result slot if the upvalue changes flavour.
- **Measured:** 1.5M calls of `x*k+y+z` run in **9.2 ms vs 43.9 ms**
  interpreted (~4.8x) on the development host.
- **Coverage:** `tests/jit/232_three_arg_upval.lua` covers the three forms,
  mutation, integer/float tag change and GC; new benchmark
  `j4/call_threearg_upval`.
- The three-argument no-upvalue path, affine/upvalue paths, macOS JIT/ABI
  skips, numeric `version_num` release-check and release-workflow
  ownership remain.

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

Local results: **254 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- Three-argument inlining with an upvalue covers only the three addition
  shapes; other operators, two upvalues, branches and nested calls remain
  on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
