# Luar 0.258 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
the numeric table materializer, table-to-array filling and the first J4
generic-for root.

## Highlights

- **`ffi.array_number_table(a [, count])`.**  Materialises a numeric cdata
  array/pointer as a Lua table in one C pass, with the `array_numbers`
  conversions: signed/unsigned 8-byte values become Lua numbers (unsigned
  above `math.maxinteger` becomes a float), and `_Bool` is rejected.  1M
  `int64_t` builds in ~9.2 ms.
- **`ffi.array_fill(a, t [, count])`.**  Copies a Lua table into a cdata
  array/pointer in one C pass using the normal assignment conversions,
  including cdata-scalar, pointer and aggregate values; prefixes, empty
  tables and the usual error paths are covered.
- **J4 TFOR root.**  J4 records an `OP_TFORLOOP` root when the preceding
  `TFORCALL` targets `ffi.array_values`/`array_iter`/`array_numbers`.  The
  body IR ends in `LUAR_IR_TFORNEXT`, which runs one validated VM step and
  exits on exhaustion/mismatch; arbitrary iterators, 8-byte and bool values
  stay interpreted.  On 1M elements `array_values` sums drop from ~11.1 ms
  interpreted to ~7.6 ms (float32/double/int32, ~1.4-1.5x); the
  `j4/tfor_bulk_sum` benchmark reports 6.9 ms versus 11.2 ms with the JIT
  off.  Inlining the per-element helper is the next optimization.
- **Product patch.**  The scratch luatorch int64 path using
  `array_numbers`/`array_number_table` lowers `iter` from 577.8 to ~10 ms
  and `totable` from 509.4 to ~9.8 ms; the checked consumer patch is in
  `contrib/luatorch-bulk.patch`.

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

Local results: **234 core/JIT test files**, **318 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate.
The release tarball reports `Luar 0.258.0`.

## Known limitations

- J4 TFOR roots cover only the bulk FFI iterators and scalar elements with
  a stable tag; arbitrary iterators, 8-byte and bool values stay on the
  interpreter.  The emitter calls `luar_trace_bulk_tforcall` per element,
  so the win is bounded by that call.
- `array_number_table` and `array_numbers` reject `_Bool`; use
  `array_values`/`array_totable` for boolean arrays.
- `array_fill` now follows normal assignment conversions; a failed
  conversion reports the FFI conversion error rather than a synthetic
  "unsupported value" message.
- The luatorch patch is consumer-side; it skips `canonical_double` for
  ordinary values, so non-canonical NaN payloads are preserved.
