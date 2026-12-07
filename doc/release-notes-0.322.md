# Luar 0.322 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
folds the squared product chain.

## Highlights

- **`x*k*y*k` → `(k*k)*(x*y)`.**  With one shared integer upvalue, J4
  loads k once, squares it in the result slot, computes x*y in the dead x
  slot, and multiplies.  Integer wrap is preserved.
- **Measured:** 1.5M calls run in **9.0 ms vs 47.7 ms** interpreted
  (~5.3x).
- **Coverage:** `tests/jit/245_chain_product2.lua` covers overflow at
  `math.maxinteger`, mutation, tag change and GC; new benchmark
  `j4/call_leaf_chain2`.
- Shared float k stays on the fallback so rounding is unchanged.
- All previous affine/upvalue, shared-fold and three-argument paths,
  macOS JIT/ABI skips, numeric `version_num` release-check and
  release-workflow ownership remain.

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

Local results: **267 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- The squared fold is integer-only; float shared k keeps the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
