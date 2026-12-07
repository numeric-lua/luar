# Luar 0.320 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
folds the shared integer product leaf.

## Highlights

- **`x*k*(y*k)` → `(k*k)*(x*y)`.**  The shared integer upvalue is loaded
  once and squared in the result slot; `x*y` runs in the dead x slot.  Use
  three multiplies and one ULOAD instead of two ULOADs.
- **Measured:** 1.5M calls run in **8.8 ms vs 46.5 ms** interpreted
  (~5.3x).
- **Coverage:** `tests/jit/242_shared_mul.lua` covers overflow at
  `math.maxinteger`, mutation, tag change and GC; new benchmark
  `j4/call_leaf_shared_mul`.
- Shared float product keeps the two-load path so rounding is unchanged.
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

Local results: **264 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- The product fold is integer-only; shared float multiplication stays on
  the two-load path.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
