# Luar 0.261 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the inlined J4 generic-for root to unsigned 64-bit values while they
fit a Lua integer.

## Highlights

- **`uint64_t` through `ffi.array_numbers` is a J4 TFOR root while values
  fit `lua_Integer`.**  The native step checks every 64-bit value before
  writing; the first value above `math.maxinteger` exits to the
  interpreter at `TFORCALL`, so the exact float fallback is preserved.
  `tests/jit/224_tfor_int64_ir.lua` covers an all-fitting 1000-element
  trace and an array ending in `2^63`.
- **Signed int64 and scalar paths remain.**  The inline `TFORNEXT` from
  0.259/0.260 still covers float32/double/int32/uint16/int8/int16 and
  signed int64 `array_numbers`, with width and signedness validated once
  per trace entry.
- Everything from 0.260.1 remains: width-guarded trace reuse,
  `ffi.array_numbers`, `ffi.array_number_table`, `ffi.array_fill`, the
  0.258 J4 TFOR root and the consumer-side luatorch patch.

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

Local results: **235 core/JIT test files**, **318 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.  The tarball reports `Luar 0.261.0`.

## Known limitations

- Bool elements and arbitrary Lua/C iterators remain interpreted; an
  unsigned value above `math.maxinteger` exits the trace by design.
- `array_values`/`array_iter` 8-byte values still allocate cdata.
- The luatorch patch is consumer-side and preserves non-canonical NaN
  payloads instead of calling `canonical_double`.
