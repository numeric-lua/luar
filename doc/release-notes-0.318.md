# Luar 0.318 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
folds the shared integer three-argument leaf.

## Highlights

- **`x*k + y*k + z` → `(x+y)*k + z`.**  The two-upvalue three-argument
  inliner now accepts one shared upvalue and uses a single ULOAD plus one
  multiply.  Integer wrap semantics are preserved; a float or otherwise
  changed k falls back through the closure-restoring ULOAD.
- **Measured:** 1.5M calls run in **9.3 ms vs 52.1 ms** interpreted
  (~5.6x).
- **Coverage:** `tests/jit/239_shared_three_arg.lua` covers overflow at
  `math.maxinteger`, mutation, tag change and GC; new benchmark
  `j4/call_threearg_shared`.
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

Local results: **261 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- Only the integer shared add form is folded; shared float and
  subtraction/three-operation forms keep their existing paths.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
