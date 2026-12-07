# Luar 0.305 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
generalizes the two-upvalue affine inliner to subtraction and multiplication.

## Highlights

- **Affine `+`, `-`, `*`.**  J4 accepts `function (x) return x * k + c end`,
  `x * k - c` and `x * k * c` with two captured numeric upvalues, both
  integer or both float.  Integer bodies use `MUL`/`ADD`/`SUB`; float
  bodies use `FMUL`/`FADD`/`FSUB` and `ULOADF`.  The second load uses the
  dead argument slot; failure restores the closure into the function slot
  before exiting at the CALL pc.
- **Semantics.**  Both upvalues are re-read each iteration, so same-type
  mutation stays native and integer/float tag changes fall back exactly.
  Tests cover direct and indirect loops, `+`/`-`/`*` for both flavours,
  mutation, tag changes, GC and the temp-before-GETUPVAL fallback.
- **Performance** (1.5M calls, development host): integer affine 9.9 ms vs
  40.2 ms interpreted (~4.1x); float affine 15.7 ms vs 43.2 ms (~2.8x).
  Benchmark rows `j4/call_leaf_upval2` and `j4/call_leaf_upval2f`.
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

- Only the exact `x*k OP c` shape with two upvalues of the same numeric
  flavour is accepted; mixed int/float, other operand orders, branches and
  nested calls remain on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
