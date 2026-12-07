# Luar 0.316 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
completes the three-argument/one-upvalue J4 matrix.

## Highlights

- **Three-operation product forms.**  `x+y*z*k`, `x-y*z*k` and `x*y*z*k`
  now execute as J4 traces.  The `y*z` product runs in the result slot,
  `k` is loaded into a dead parameter slot, and the final operation
  combines the result with `x` (or multiplies the running product).
- **Coverage:** `tests/jit/234_three_op_forms.lua` checks all three forms,
  native execution, k mutation, integer/float tag change and GC.
- **Full matrix:** all 18 `x OP y OP z` + one-upvalue combinations now
  execute natively.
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

Local results: **256 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- The three-argument/one-upvalue matrix remains integer-parameter only;
  float parameters and two-upvalue three-argument combinations beyond
  `x*k+y*c+z` stay on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
