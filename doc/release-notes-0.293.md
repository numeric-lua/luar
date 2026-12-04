# Luar 0.293 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
comparison coverage for integer cdata, enums and pointers to the FFI suite.

## Highlights

- **`tests/ffi/473_ffi_compare_extra.lua`** pins `int64_t` and `uint64_t`
  cdata comparisons against integral Lua numbers (equality, ordering,
  negative values and values above 32 bits), enum cdata comparisons with
  integers and other enum cdata (including a negative enumerator), and
  pointer equality, ordering and differences for pointers into one array,
  including NULL and const-qualified pointers.
- The new `compare_extra` differential case compares the same matrix with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **48/48** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **477 FFI test files**, the
LuaJIT guard 48/48 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.293.0`.

## Known limitations

- Only integral Lua numbers are compared with 64-bit integer cdata; NaN and
  fractional values have conversion-specific rules and are not asserted.
- Pointer ordering is asserted only for pointers into the same array, never
  across unrelated objects; `uint64_t` values larger than 2^53 are built from
  cdata rather than from a Lua number literal.
- Tests-only release; no runtime semantics changed.
