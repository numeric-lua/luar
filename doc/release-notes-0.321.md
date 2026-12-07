# Luar 0.321 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
adds the two-argument product chain to the J4 leaf-call inliner.

## Highlights

- **`x*k*y`.**  One captured numeric upvalue; k loads into the result
  slot, multiplies x, then multiplies y.  No extra scratch slot is needed
  and a failed load leaves the closure intact for the interpreter.
- **Measured:** 1.5M calls run in **9.5 ms vs 44.7 ms** interpreted
  (~4.7x).
- **Coverage:** `tests/jit/244_chain_product.lua` covers integer/float k,
  overflow at `math.maxinteger`, mutation, tag change and GC; new
  benchmark `j4/call_leaf_chain`.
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

Local results: **266 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- Only the exact `x*k*y` chain is accepted; longer chains and `x*k*y*k`
  keep their existing paths.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
