# Luar 0.303 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the J4 leaf-call inliner to affine bodies with two captured integer
upvalues.

## Highlights

- **Two-upvalue affine leaf inlining.**  J4 now accepts
  `function (x) return x * k + c end` where `k` and `c` are captured integer
  upvalues.  The first load reuses the function slot; after the multiply
  the argument slot is dead and holds the second upvalue.  If the second
  load fails (for example `c` changes to a float), the helper restores the
  closure into the function slot before exiting at the CALL pc, so the
  interpreter can still perform the original call.  Values are re-read
  every iteration, so same-type mutation stays native and tag changes fall
  back exactly.
- **Measured:** 1.5M calls of the affine closure run in **9.9 ms vs
  40.2 ms** interpreted (~4.1x) on the development host.
- **Coverage:** `tests/jit/226_inline_upval_ir.lua` now covers direct and
  indirect affine loops, value mutation, integer-to-float tag change, GC
  pressure and the unsupported temp-before-GETUPVAL fallback.  The
  macOS-specific JIT/ABI test skips and the `luar.version_num` numeric pin
  are included; the 0.302.1 release remains the runtime fix for 0.302.
- **Benchmark:** new `j4/call_leaf_upval2` row.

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

- The second upvalue uses the dead argument slot; the accepted shape is
  exactly `x*k + c` with integer upvalues and one parameter.  Other
  two-upvalue bodies, branches and nested calls remain on the fallback.
- `ULOADI` continues to embed the closure identity; the CGUARD and the
  per-iteration upvalue reload keep the current accepted bodies exact.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
