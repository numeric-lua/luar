# Luar 0.260.1 release notes

This is a safety patch for the J4 generic-for root introduced in 0.260.

## Fix

- **Validate the element width on J4 TFOR entry.**  A trace is recorded
  for a specific `ArrayIterState` kind *and* width.  The same Proto can be
  called later with an `int16_t`/`int8_t` array while the recorded trace
  still says `int32_t`; the entry now rejects that state and exits to the
  interpreter instead of performing 4-byte loads with the wrong width.
  `tests/jit/224_tfor_int64_ir.lua` covers an int32 -> int16 reuse.
- `tests/ffi/320_bulk_fuzz.lua` now drives `array_numbers`/
  `array_values` through the J4 TFOR root for randomized numeric kinds,
  including signed int64 and the int64 cdata fallback.

There is no API or performance change relative to 0.260.0.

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
14/14.  The tarball reports `Luar 0.260.1`.

## Known limitations

- `uint64_t`, bool elements, `array_values`/`array_iter` 8-byte values
  and arbitrary iterators remain on the interpreted path.
- The luatorch patch is consumer-side and preserves non-canonical NaN
  payloads instead of calling `canonical_double`.
