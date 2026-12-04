# Luar 0.297 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
integer cdata arithmetic coverage to the FFI suite.

## Highlights

- **`tests/ffi/477_ffi_integer_arith.lua`** pins integer cdata arithmetic
  with `tonumber` comparisons: `int64_t` and `uint64_t` addition,
  subtraction and multiplication wraparound (including `INT64_MIN`, zero and
  `UINT64_MAX` boundaries), the four sign combinations of signed division
  and modulo (truncation toward zero, remainder with the dividend's sign),
  and unsigned `uint32_t`/`uint64_t` division and modulo.
- The test also documents 32-bit behaviour on both LuaJIT builds: `int32_t`
  and `uint32_t` arithmetic is promoted to a 64-bit result, so the 32-bit
  wrap is observed by narrowing the result with `ffi.cast`; the differential
  case prints both the wide and narrowed values.
- The new `integer_arith` differential case compares the same matrix with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **52/52** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **481 FFI test files**, the
LuaJIT guard 52/52 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.297.0`.

## Known limitations

- 64-bit results are compared with `tonumber` only at values exactly
  representable as a Lua number; `UINT64_MAX` itself is observed through
  wrap-back to small values and its odd remainder, never through a lossy
  conversion.
- `int32_t`/`uint32_t` arithmetic does not wrap inside the operation: both
  LuaJIT builds compute a 64-bit result, and the 32-bit wraparound is
  asserted at an explicit `ffi.cast` narrowing step.
- Shifts and division by zero are excluded (unspecified for this contract).
- Tests-only release; no runtime semantics changed.
