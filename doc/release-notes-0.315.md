# Luar 0.315 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the three-argument/one-upvalue J4 inliner with product-first shapes.

## Highlights

- **`x*k + y*z` and `x*k - y*z`.**  These product-first bytecodes are now
  inlined: `x*k` runs in the result slot, `y*z` in the dead x slot, and the
  final add/sub combines them.  The upvalue is re-read per call and a bad
  flavour leaves the closure intact.
- **Coverage:** `jit/232` now checks both product-first forms, trace
  execution and k mutation alongside the original `x*k+y+z` family.
- **Full 3-argument matrix:** 12 of the 18 `x OP y OP z` + upvalue shapes
  execute natively; the six three-operation `y*z*k` shapes remain on the
  fallback.
- All previous affine/upvalue and three-argument paths, macOS JIT/ABI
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

Local results: **255 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- The remaining six three-operation forms (`x+y*z*k`, `x-y*z*k`,
  `x*y*z*k` and variants) still fall back; they need a third-op parser.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
