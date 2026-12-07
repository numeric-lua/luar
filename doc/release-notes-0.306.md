# Luar 0.306 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
allows mixed integer/float upvalues in the two-upvalue affine J4 inliner.

## Highlights

- **Mixed numeric upvalues.**  `function (x) return x * k + c end` and its
  `-`/`*` variants now inline when one upvalue is an integer and the other
  a float.  The first product follows the `k` flavour (`MUL` for integer,
  `FMUL` for float); the final operation uses `FADD`/`FSUB`/`FMUL` when
  either upvalue is float, applying Lua's mixed promotion.  The second
  load still uses the dead argument slot and restores the closure into the
  function slot on failure.
- **Consistency fix.**  `ULOADI` is now typed as an integer producer in
  the float-consistency pass; previously an integer-first/float-second
  trace was recorded but rejected at install (`ir_install_rejects`).
- **Coverage:** all six mixed combinations (three operators × int-k/
  float-c and float-k/int-c) execute as traces; `jit/226` checks mutation
  and tag changes for both orders.
- The 0.305 same-flavour `+`/`-`/`*` paths, the macOS JIT/ABI skips, the
  numeric `version_num` release-check and the release-workflow ownership
  remain in place.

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

- Only the exact `x*k OP c` shape is accepted; other operand orders,
  branches, nested calls and two-argument affine closures remain on the
  fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
