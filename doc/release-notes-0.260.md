# Luar 0.260 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the inlined J4 generic-for root to signed 64-bit integers.

## Highlights

- **Signed int64 through `ffi.array_numbers` is a J4 TFOR root.**  The
  inline step loads the full 8-byte signed value and writes a Lua integer,
  with the same once-per-entry state validation as the scalar paths.
  On 1M elements a sum drops from **10.23 ms interpreted to 2.51 ms** with
  `ir=1` (~4.1x).  Signed values at `math.mininteger`/`math.maxinteger`
  are exact.
- **Unsigned 64-bit stays exact on the fallback path.**  Values above
  `math.maxinteger` can switch between integer and float, so
  `uint64_t` is deliberately not rooted; `jit/224_tfor_int64_ir.lua`
  checks the fallback against the interpreter.
- Everything from 0.259 remains: the inlined `TFORNEXT` for scalar
  `array_values`/`array_numbers`/`array_iter` (float32 3.3x, double 4.3x,
  int32 3.8x on 1M sums), `ffi.array_numbers`, `ffi.array_number_table`,
  `ffi.array_fill` and the consumer-side luatorch patch.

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

Local results: **235 core/JIT test files** (224 JIT), **318 FFI test
files**, the official Lua 5.5.1 suite 31/31 with canonical PASS, the
5000-case cdef fuzzer, ASan/UBSan clean, shared-library checks and the
benchmark gate 14/14.  The release tarball reports `Luar 0.260.0`.

## Known limitations

- `uint64_t`, bool elements, `array_values`/`array_iter` 8-byte values
  (which need cdata allocation) and arbitrary Lua/C iterators stay on the
  interpreted path.
- The J4 state is validated once per trace entry; a closure/kind mismatch
  exits safely to the interpreter.
- The luatorch patch is consumer-side and preserves non-canonical NaN
  payloads instead of calling `canonical_double`.
