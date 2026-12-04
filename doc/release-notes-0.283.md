# Luar 0.283 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
`ffi.gc` finalizer lifecycle coverage.

## Highlights

- **`tests/ffi/463_ffi_gc.lua`** pins finalizer replacement (only the last
  finalizer runs), clearing with `nil`, re-arming after a clear, the cdata
  identity returned by `ffi.gc`, struct values being accepted and the
  table/number error paths.
- The new `ffi_gc` differential case compares the deterministic lifecycle
  counts and identity/output shape with LuaJIT (**38/38**).
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **467 FFI test files**, the
LuaJIT guard 38/38, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
`release-check`/`test-dist` clean.  The tarball reports `Luar 0.283.0`.
