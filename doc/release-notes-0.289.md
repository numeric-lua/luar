# Luar 0.289 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
callback-cast coverage to the FFI suite.

## Highlights

- **`tests/ffi/469_ffi_callback_casts.lua`** pins Lua functions cast to C
  function-pointer ctypes: zero to three scalar arguments, integer and
  double returns, `const char *`/`int *`/`void *` arguments (including NULL,
  interior pointers and write-back), callbacks invoked repeatedly, implicit
  Lua-function conversion at a C call site, and C function-pointer identity
  through cast and `void *` round-trips.
- The new `callback_casts` differential case compares the same matrix with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **44/44** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **473 FFI test files**, the
LuaJIT guard 44/44 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.289.0`.

## Known limitations

- The case exercises scalar and pointer callbacks only; callbacks that take
  or return structs by value stay in the existing `struct_abi` and
  `call_pair_cb` tests.
- Tests-only release; no runtime semantics changed.
