# Luar 0.314 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
completes the three-argument integer leaf matrix in J4.

## Highlights

- **All nine `x OP y OP z` shapes.**  J4 now inlines every combination of
  `+`, `-` and `*` in two chained operations over three integer parameters,
  including the precedence/product-first bytecode `x+y*z` and `x-y*z`
  (product into the temp, then add/subtract x).
- **Coverage:** `tests/jit/230_three_arg_ir.lua` runs all nine forms and
  checks that all of them execute as native traces.  Existing benchmark
  `j4/call_threearg` measures the same call/return shape.
- **Prior forms:** the affine/upvalue matrix, three-argument upvalue and
  three-argument/two-upvalue paths remain; macOS JIT/ABI skips, numeric
  `version_num` release-check and release-workflow ownership remain.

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

- The three-argument no-upvalue matrix is integer-only; float arguments
  and other shapes stay on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
