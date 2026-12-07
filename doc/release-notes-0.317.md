# Luar 0.317 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
folds shared integer upvalues in the J4 leaf-call inliner.

## Highlights

- **`x*k + y*k` / `x*k - y*k` fold.**  For a shared integer upvalue the
  inliner now computes `(x ± y)*k` with one ULOAD instead of loading k
  twice.  Integer wrap semantics are preserved, including overflow at
  `math.maxinteger`/`math.mininteger`; a float or otherwise changed k
  falls back through the closure-restoring ULOAD.
- **Measured:** 1.5M calls run in **8.9 ms vs 52.2 ms** interpreted
  (~5.9x), up from ~2.3x before the fold.
- **Coverage:** `tests/jit/238_shared_affine_ir.lua` covers add/sub,
  overflow, mutation, tag change and GC; new benchmark
  `j4/call_leaf_shared`.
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

Local results: **260 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- The fold applies only to integer shared upvalues and add/sub; float
  shared k keeps the two-load path, and `x*k * (y*k)` is unchanged.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
