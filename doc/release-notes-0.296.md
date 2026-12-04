# Luar 0.296 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
a `sizeof`/`alignof` matrix to the FFI suite.

## Highlights

- **`tests/ffi/476_ffi_layout_matrix.lua`** pins a layout matrix: scalar
  types (`char` through `double`, plus `bool`), fixed arrays and array
  typedefs (including multidimensional arrays and arrays of structs), nested
  structs and unions (unions containing structs, structs containing unions
  and arrays, deeper nesting), packed structs declared with
  `__attribute__((packed))` and with `#pragma pack(1/2)`, and pointer and
  function-pointer types.  Sizes, alignments and field offsets are asserted
  against the C ABI.
- The new `layout_matrix` differential case prints the same matrix with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **51/51** each.
- Flexible array members are excluded from the matrix: the intentional
  divergence documented in 0.291 makes them unsuitable for a differential
  case.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **480 FFI test files**, the
LuaJIT guard 51/51 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.296.0`.

## Known limitations

- Expected sizes and alignments are the LP64 C ABI used by the test
  platforms; `long double` and other platform-varying scalar types are not
  part of the matrix.
- Flexible array members are not covered here, by design; their
  `sizeof`/`offsetof` behaviour is pinned separately in the 0.291 tests.
- Tests-only release; no runtime semantics changed.
