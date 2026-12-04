# Luar 0.290 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
variadic-call shape coverage to the FFI suite.

## Highlights

- **`tests/ffi/470_ffi_vararg_shapes.lua`** pins `snprintf`-style calls with
  zero to four variadic arguments: `int`/`long long`/`unsigned long long`
  casts, cast and promoted doubles, `%s` with an array, a cast pointer, an
  interior pointer and a Lua string, `%c`, repeated calls that reuse one
  buffer, the exact byte layout after a short write, and truncation at
  buffer sizes 0, 1, 4 and 7 as well as the exact-fit size.  Truncated calls
  still return the untruncated formatted length.
- The new `variadic_shapes` differential case compares the same matrix with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **45/45** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **474 FFI test files**, the
LuaJIT guard 45/45 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.290.0`.

## Known limitations

- Integer conversions use explicit `ffi.cast`; passing a plain Lua number to
  an integer conversion is undefined by the C ABI and is not asserted.
- Locale-sensitive conversions are avoided; the case only uses formats whose
  output is fixed in the "C" locale used by the test processes.
- Tests-only release; no runtime semantics changed.
