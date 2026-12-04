# Luar 0.286 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
`ffi.cast`/`ffi.typeof` identity coverage to the FFI suite.

## Highlights

- **`tests/ffi/466_ffi_cast_typeof.lua`** pins `ffi.typeof` as idempotent on
  a ctype and as the inverse of `ffi.new`/`ffi.cast` on cdata (scalar, array
  and struct forms), including whitespace-insensitive type names.  It also
  covers `ffi.cast` with a ctype and with a type name, pointer round-trips
  through `intptr_t` and `void *`, `ffi.istype` with both forms, and the
  invalid-type/missing-value error paths.
- The new `cast_typeof` differential case compares the same matrix with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **41/41** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **470 FFI test files**, the
LuaJIT guard 41/41 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.286.0`.

## Known limitations

- Out-of-range floating-point to `int32_t` conversion is deliberately not
  asserted: it is undefined C behaviour in LuaJIT and the two reference 2.1
  builds disagree (wrap-around vs. saturation).  The case uses in-range
  values and well-defined narrowing for the fixed-width integer types.
- Tests-only release; no runtime semantics changed.
