# Luar 0.245 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
the write half of the numeric cdata index fast path.

## Highlights

- **Numeric cdata writes bypass `__newindex`.**  Lua booleans and numbers
  assigned to `_Bool`, enum, 1/2/4-byte integer and 4/8-byte float elements
  of a cdata array or pointer are stored directly, with C truncation and
  truth-normalisation rules.  Cdata scalars, strings, `nil`, 8-byte
  elements, aggregates, metatypes and non-cdata userdata keep the regular
  conversion and error path, so values and messages are unchanged.
- **Measured effect.**  On 1M elements an interpreted `int32_t` fill drops
  from 131.2 to 26.1 ms and a `double` fill from 126.7 to 25.4 ms (5.0x
  each).  The read fast path is unchanged (29.6 -> 28.3 ms, noise), and
  simple J2-compiled loops remain faster than either helper.
- **Coverage.**  `tests/ffi/317_cdata_fast_write.lua` covers narrow and
  unsigned truncation, float/double values, `_Bool` truth including NaN,
  enums, pointers, cdata-scalar and metatype fallbacks, bounds/NULL/nil
  errors and interpreted-loop writes.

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

Local results: 233 core test files, 314 FFI test files, the official Lua
5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer,
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14
(`object/metatable` 0.02x, `numeric/int_sum` 0.11x, `table/array` 0.11x).
The release tarball reports `Luar 0.245.0`.

## Known limitations

- Both index fast paths are scalar-only.  8-byte integer elements remain
  cdata scalars, and structs, pointers, arrays, metatype numeric indexes
  and cdata-scalar values stay on the regular conversion path.
- Lua-level tensor iteration in luatorch remains far from LuaJIT parity.
  The read fast path improves it 1.6x; generic-for roots and Lua-to-Lua
  call inlining are still the main gap (`doc/jit-design.md` §13).
- Call-heavy interpreted loops still pay the per-backedge JIT check
  (`string/format` ~1.24x, `coroutine/ping_pong` ~1.27x, `numeric/fib`
  ~1.19x relative to stock Lua).
