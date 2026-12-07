# Luar 0.308 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the J4 leaf-call inliner to two-argument leaves with one captured
upvalue.

## Highlights

- **Two-argument upvalue leaves.**  J4 accepts
  `function (x, y) return x * k + y end` and
  `function (x, y) return x + y * k end` with one captured integer or
  float upvalue.  The multiply runs in the function/result slot; the
  other parameter is the final operand, so no extra scratch slot is
  needed.  A failed upvalue load leaves the closure in place for the
  interpreter's original CALL.
- **Measured:** 1.5M calls of `x*k+y` run in **8.7 ms vs 41.8 ms**
  interpreted (~4.8x) on the development host.
- **Coverage:** `jit/226` covers both forms, upvalue mutation, integer/
  float tag change and GC pressure; new benchmark
  `j4/call_leaf_upval2arg`.
- The affine one- and two-upvalue paths, macOS JIT/ABI skips, numeric
  `version_num` release-check and release-workflow ownership remain in
  place.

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

Local results: **249 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- Only one captured upvalue and the exact `x*k+y`/`x+y*k` shapes are
  accepted; two upvalues with two arguments, other operand forms,
  branches and nested calls remain on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
