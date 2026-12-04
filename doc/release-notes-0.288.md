# Luar 0.288 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
`ffi.string`/`ffi.copy`/`ffi.fill` edge coverage to the FFI suite.

## Highlights

- **`tests/ffi/468_ffi_string_copy_edges.lua`** pins the safe edges of the
  three helpers: `ffi.copy` from a Lua string copies the terminating NUL by
  default, `ffi.fill` defaults to zero bytes, zero-length copy/fill are
  no-ops that leave sentinels intact, `ffi.string(ptr, 0)` returns `""` even
  on interior pointers, a size-0 `char` array is valid, and cdata sources
  require an explicit length.
- The new `string_copy_edges` differential case compares the same edge
  matrix with LuaJIT against both reference builds — the local development
  build and the Ubuntu 2.1 release — **43/43** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **472 FFI test files**, the
LuaJIT guard 43/43 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.288.0`.

## Known limitations

- The case deliberately stays inside defined behaviour: overlapping
  `ffi.copy` ranges and reads past a cdata object's size are undefined in
  LuaJIT, so they are not asserted.
- Tests-only release; no runtime semantics changed.
