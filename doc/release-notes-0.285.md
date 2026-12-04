# Luar 0.285 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
struct-metatype operator coverage to the FFI suite.

## Highlights

- **`tests/ffi/465_ffi_metatype_ops.lua`** pins `__eq`, `__lt`, `__le`,
  `__len`, `__concat` and `__tostring` on an `ffi.metatype` struct, including
  the derived `~=`, `>` and `>=` operators, comparison against a different
  struct type, a number and `nil`, and the invalid-type/non-table metatable
  errors.
- The new `metatype_ops` differential case compares the same operator matrix
  with LuaJIT against both reference builds — the local development build and
  the Ubuntu 2.1 release — **40/40** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **469 FFI test files**, the
LuaJIT guard 40/40 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.285.0`.

## Known limitations

- The default cdata rendering (for a metatype without `__tostring`) includes
  an address and an internal struct tag that differ between LuaJIT builds, so
  the differential case does not compare it; the unit test only checks the
  `cdata<struct` prefix.
- Tests-only release; no runtime semantics changed.
