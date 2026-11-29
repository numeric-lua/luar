# Luar 0.259 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
inlines the J4 bulk generic-for step.

## Highlights

- **Native `TFORNEXT` step.**  J4 no longer calls a C helper for every
  element of a generic-for over `ffi.array_values`, `ffi.array_iter` or
  `ffi.array_numbers`.  The `ArrayIterState*` is extracted and validated
  once per trace entry, cached in a stack slot, and the loop reads and
  advances the state natively: scalar loads, result TValue writes,
  index-only/index+value `array_iter`, and value-only
  `array_values`/`array_numbers`.  A new closure of the same
  function/kind is recognized on the next entry; exhaustion writes nils
  and finishes the trace successfully; an unsupported kind or a failed
  validation exits to the interpreter.
- **Measured on 1M `array_values` sums** (trace flushed and warm):
  float32 11.21 -> **3.37 ms** (3.3x), double 13.72 -> **3.21 ms**
  (4.3x), int32 14.27 -> **3.76 ms** (3.8x).  Against 0.258's
  helper-per-element trace (~7.3-8.0 ms), this is another ~2.2-2.4x.
  `tests/jit/223_tfor_bulk_ir.lua` covers float32/double/int32/uint16,
  a second (nil) `array_values` result, index-only and index+value
  `array_iter`, `array_numbers`, repeat calls, changed accumulator,
  empty/single arrays, non-bulk iterators and int64 fallback.
- **Everything from 0.258 remains**: `ffi.array_numbers`,
  `ffi.array_number_table`, `ffi.array_fill`, the consumer-side luatorch
  patch and the 0.258 J4 TFOR root.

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
fuzzer, ASan/UBSan clean, the shared-library checks and the benchmark
gate 14/14.  The release tarball reports `Luar 0.259.0`.

## Known limitations

- 8-byte and boolean elements, and arbitrary (non-bulk) iterators, stay
  on the interpreter's path; `array_values`/`array_iter` 8-byte values
  still need cdata allocation.
- The state is validated once per trace entry, not per element.  A trace
  is reused only while the closure function and element kind match; a
  mismatch exits to the interpreter and is safe.
- The luatorch patch is consumer-side and preserves non-canonical NaN
  payloads instead of calling `canonical_double`.
