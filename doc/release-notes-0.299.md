# Luar 0.299 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
`ffi.copy` coverage to the FFI suite.

## Highlights

- **`tests/ffi/479_ffi_copy.lua`** pins `ffi.copy` between arrays, strings
  and cdata pointers: array-to-array copies with explicit lengths (including
  interior destinations), string sources with the implicit length that
  copies the trailing NUL, explicit string lengths that copy exactly the
  requested bytes (with or without a NUL, and through embedded NUL bytes),
  typed `int` arrays with an explicit `ffi.sizeof` length, and copies between
  pointer cdata.
- Disjoint ranges of one buffer are covered in both directions.  Every copy
  in the test uses non-overlapping source and destination ranges:
  `ffi.copy` is memcpy-like, so overlapping copies are undefined and are
  deliberately excluded.
- Zero lengths are covered for arrays, strings, zero-sized arrays and a nil
  source; they return no values and leave the destination untouched.  The
  unit test also pins the error paths for missing, negative and
  out-of-bounds lengths, invalid source/destination types, scalar cdata and
  NULL pointers.
- The new `copy_matrix` differential case compares the safe subset with
  LuaJIT against both reference builds — the local development build and
  the Ubuntu 2.1 release — **54/54** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **483 FFI test files**, the
LuaJIT guard 54/54 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.299.0`.

## Known limitations

- The differential case excludes negative and out-of-bounds lengths, NULL
  pointers with non-zero lengths, and bool/float length coercion: LuaJIT
  either performs an unchecked copy or crashes on those inputs, so they are
  not portable contracts.  The unit test asserts Luar's checked behaviour
  for them instead.
- No overlapping copy is tested or promised.  `ffi.copy` implementations
  may use either `memcpy` or `memmove`; only disjoint ranges are specified.
- Tests-only release; no runtime semantics changed.
