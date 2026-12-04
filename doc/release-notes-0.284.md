# Luar 0.284 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
`ffi.load` namespace and global-flag coverage.

## Highlights

- **`tests/ffi/464_ffi_load_global.lua`** pins `ffi.load("c", true)` and
  `ffi.load("c", false)`: both return a namespace userdata whose declared
  symbols are callable, symbol lookup also works through `ffi.C`, each load
  is a distinct namespace object, and a missing library fails with either
  flag.
- The new `load_global` differential case compares that behaviour with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **39/39** each.  The `global` flag changes only
  dlopen visibility in LuaJIT; no load-order-dependent behaviour is asserted
  here.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **468 FFI test files**, the
LuaJIT guard 39/39 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.284.0`.

## Known limitations

- The differential case exercises the accepted `global` flag but cannot
  observe `RTLD_GLOBAL` symbol visibility portably: the process already
  loads libc globally, so true and false are observationally equivalent for
  the libc namespace.
- Tests-only release; no runtime semantics changed.
