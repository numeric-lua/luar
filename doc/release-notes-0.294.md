# Luar 0.294 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
errno contract coverage to the FFI suite.

## Highlights

- **`tests/ffi/474_ffi_errno_contract.lua`** pins the `ffi.errno` contract:
  `ffi.errno(new)` returns the previous errno and installs the new value,
  errno set by a successful C helper call survives that call and a later
  successful call that does not touch errno, errno survives a `pcall` whose
  argument conversion fails before the C function runs, and `ffi.errno(0)`
  returns the previous value and clears the slot.
- The new `errno_contract` differential case covers the same sequence with
  LuaJIT against both reference builds — the local development build and the
  Ubuntu 2.1 release — **49/49** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **478 FFI test files**, the
LuaJIT guard 49/49 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.294.0`.

## Known limitations

- Errno is only asserted for values a helper explicitly installs; no
  specific platform errno constant (such as `ENOENT`) is assumed.
- The conversion-error check relies on argument conversion happening before
  the C call, which both reference LuaJIT builds and Luar implement; a C
  function that itself modifies errno is not used for that step.
- Tests-only release; no runtime semantics changed.
