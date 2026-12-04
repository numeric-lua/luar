# Luar 0.292 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
extern data-symbol coverage to the FFI suite.

## Highlights

- **`tests/ffi/472_ffi_extern_globals.lua`** pins `ffi.cdef` `extern` data
  symbols: a scalar `int` and a `double` read and written from Lua and
  cross-checked through C helper functions, a character-array global written
  element by element and read with `ffi.string`, an integer-array global with
  `sizeof`/`ffi.istype` and address identity against a C pointer, and the
  libc `optind` scalar accessed and written through `ffi.C`.  The new symbols
  live in the existing test helpers, so the tests do not touch unrelated
  process state.
- The new `extern_globals` differential case compares the same matrix with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **47/47** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **476 FFI test files**, the
LuaJIT guard 47/47 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.292.0`.

## Known limitations

- The data symbols come from the test helper library and are loaded with
  `ffi.load`, not from `ffi.C`; only `optind` (a plain libc `int` global)
  exercises the `ffi.C` data path.  The case restores every value it writes.
- The address checks compare only pointers that provably name the same
  storage; no ordering between unrelated objects is asserted.
- Tests-only release; no runtime semantics changed.
