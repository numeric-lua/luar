# Luar 0.307 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
accepts the reversed operand order in the two-upvalue affine J4 inliner.

## Highlights

- **Reversed affine `c OP (x*k)`.**  J4 accepts `c + x*k`, `c - x*k` and
  `c * (x*k)` with two captured numeric upvalues, including mixed
  integer/float pairs.  The emitted sequence loads `k` first, multiplies
  the argument in the function slot, loads `c` into the dead argument
  slot, then applies the final op with `c` as the left operand, so
  subtraction remains `c - x*k`.  Failure restoring `c` restores the
  closure into the function slot before exiting at the CALL pc.
- **Coverage:** `jit/226` checks the three reversed operators, trace
  execution, `c` mutation and tag-change fallback.  The forward
  `x*k OP c`, mixed-flavour and float/integer variants from 0.304-0.306
  remain covered.
- The macOS JIT/ABI skips, numeric `version_num` release-check and
  release-workflow ownership remain in place.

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

- Only the exact `x*k OP c` and `c OP (x*k)` shapes with one parameter and
  two numeric upvalues are accepted; other operand forms, branches and
  nested calls remain on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
