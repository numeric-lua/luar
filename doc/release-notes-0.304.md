# Luar 0.304 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the two-upvalue affine leaf inliner to float upvalues.

## Highlights

- **Two float upvalues.**  J4 accepts `function (x) return x * k + c end`
  when `k` and `c` are both captured floats.  It emits `ULOADF` +
  `FMUL` + `ULOADF` + `FADD`; the second load uses the dead argument slot,
  and a failed load restores the closure into the function slot before
  exiting at the CALL pc.  Both upvalues are re-read every iteration, so
  same-type mutation stays native and integer/float tag changes fall back
  exactly.
- **Measured:** 1.5M float-affine calls run in **15.7 ms vs 43.2 ms**
  interpreted (~2.8x); the integer-affine variant remains 9.9 vs 40.2 ms
  (~4.1x).
- **Coverage:** `tests/jit/226_inline_upval_ir.lua` now covers integer and
  float affine closures, mutation of either upvalue, tag changes, GC and
  the unsupported temp-before-GETUPVAL fallback.  New benchmark
  `j4/call_leaf_upval2f`.
- The macOS JIT/ABI skips, the numeric `version_num` release-check and the
  release-workflow ownership documented in 0.302.1 are included.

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

- The two-upvalue inliner accepts only the exact affine `x*k + c` shape
  with both upvalues of the same numeric flavour; mixed int/float
  upvalues, other shapes, branches and nested calls remain on the
  fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
