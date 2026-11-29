# Luar 0.253 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the bulk-iterator TFOR fast path to index-only iteration.

## Highlights

- **One-variable `for i in ffi.array_iter(a)`** now takes the same
  `OP_TFORCALL` fast path: the hook writes only the index, avoids loading
  the value and skips `luaD_call`.  The two-variable index+value form and
  `ffi.array_values` are unchanged.
- **Measured effect.**  1M int32 iterations drop from 30.4 to 8.2 ms
  (3.7x, ~8.2 ns/element).  The two-variable int32 form remains ~15.7 ms
  and `array_values` on float32 ~10.2 ms.
- **Fallbacks.**  int64 elements, other iterators and active call/return
  debug hooks still use the regular C call.  Result-slot and variable-count
  semantics are unchanged.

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

Local results: 233 core test files, 316 FFI test files, the official Lua
5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer,
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14.
The release tarball reports `Luar 0.253.0`.

## Known limitations

- Still specific to Luar's bulk iterators, not arbitrary C/Lua iterators.
  The general J4 TFOR/CALLEXIT work remains (`doc/jit-design.md` §13.1).
- int64 elements and active call/return debug hooks fall back to
  `luaD_call`.
- The index-only form is mainly useful for range/index loops; direct
  J2-compiled numeric loops are still faster for arithmetic.
