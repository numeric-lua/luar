# Luar 0.246 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the numeric cdata index fast path to struct/union fields.

## Highlights

- **Numeric cdata fields bypass `__index`/`__newindex`.**  Direct
  struct/union fields and fields through a pointer-to-struct are stored
  directly when the field is a non-bitfield `_Bool`, enum, 1/2/4-byte
  integer or 4/8-byte float.  Bitfields, 8-byte fields, aggregate fields,
  missing members, metatypes and non-cdata userdata keep the regular field
  path, so values and error messages are unchanged.
- **Measured effect.**  On a two-field struct an interpreted 1M-iteration
  read/write loop drops from 221.5/251.3 ms to 56.7/54.8 ms (3.9x/4.6x).
  The array/pointer index fast paths from 0.244/0.245 are unchanged, and
  J2-compiled loops remain faster.
- **Coverage.**  `tests/ffi/318_cdata_fast_field.lua` covers int, double,
  float, bool, enum, int64 fallback, bitfields, nested struct and array
  members, pointer-to-struct and NULL/missing-member errors, dynamic keys,
  cdata-scalar values and interpreted loops.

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

Local results: 233 core test files, 315 FFI test files, the official Lua
5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer,
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14
(`object/metatable` 0.02x, `numeric/int_sum` 0.11x, `table/array` 0.11x).
The release tarball reports `Luar 0.246.0`.

## Known limitations

- The field fast paths are scalar-only.  Bitfields, 8-byte integers,
  aggregates, missing members and metatype indexes stay on the regular
  path; cdata-scalar values fall back to the regular conversion.
- The read/write fast paths cover cdata indexing and numeric fields, not
  generic Lua-to-Lua calls.  Lua-level tensor iteration in luatorch still
  needs generic-for roots and call inlining (`doc/jit-design.md` §13).
- Call-heavy interpreted loops still pay the per-backedge JIT check
  (`string/format` ~1.24x, `coroutine/ping_pong` ~1.27x, `numeric/fib`
  ~1.19x relative to stock Lua).
