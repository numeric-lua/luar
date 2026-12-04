# Luar 0.287 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
`ffi.new` conversion-matrix coverage to the FFI suite.

## Highlights

- **`tests/ffi/467_ffi_new_convert.lua`** pins the conversion rules for
  `ffi.new`: scalar `bool` from `true`, `false`, zero and nonzero numbers;
  fixed-width integer narrowing and wrap-around (`uint8_t`, `int8_t`,
  `uint16_t`, `int16_t`, `uint32_t`, `int32_t`); floating-point to integer
  truncation toward zero; `int64_t` values and rendering; table and
  positional initializers (missing elements default to zero, bool arrays use
  bit zero, nested arrays and struct field order); and the invalid
  initializer errors.
- It also pins the surprising but shared detail that a scalar bool cdata
  with value `true` does not compare equal to the Lua boolean `true`, while
  bool elements read back from arrays/structs are Lua booleans.
- The new `new_convert` differential case compares the same matrix with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **42/42** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **471 FFI test files**, the
LuaJIT guard 42/42 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.287.0`.

## Known limitations

- Out-of-range floating-point to `int32_t` conversion is deliberately not
  asserted: it is undefined C behaviour in LuaJIT and the two reference 2.1
  builds disagree (wrap-around vs. saturation).  The case uses in-range
  values and the well-defined narrowing conversions instead.
- Tests-only release; no runtime semantics changed.
