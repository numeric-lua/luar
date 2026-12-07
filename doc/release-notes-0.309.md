# Luar 0.309 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the J4 leaf-call inliner to two arguments with two captured upvalues.

## Highlights

- **`x*k OP y*c` leaves.**  J4 accepts
  `function (x, y) return x * k + y * c end` and its `-`/`*` variants with
  two captured numeric upvalues, including mixed integer/float pairs.
  `x*k` runs in the function/result slot; `y*c` runs in the dead x slot;
  the final op combines them.  A failed second load restores the closure
  into the result slot, leaving x and y intact for the interpreter's CALL.
- **Coverage:** all three operators, integer/float/mixed upvalues,
  mutation, tag change and GC are covered by `jit/226`.
- **Existing paths:** the one-upvalue/two-argument and one/two-upvalue
  affine forms, macOS JIT/ABI skips, numeric `version_num` release-check
  and release-workflow ownership remain in place.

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

- Only the exact `x*k OP y*c` shapes with two parameters and two numeric
  upvalues are accepted; other operand forms, branches and nested calls
  remain on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
