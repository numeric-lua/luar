# Luar 0.282 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
platform-surface coverage to the FFI suite.

## Highlights

- **`tests/ffi/462_platform.lua`** covers `ffi.os`/`ffi.arch`, every ABI flag
  (including the mutually exclusive hardfp/softfp pair), `ffi.NULL` identity
  with `ffi.cast("void *", 0)` and `nil`, the LuaJIT previous-value
  `ffi.errno(new)` contract, an unknown `ffi.abi` flag returning `false`,
  `ffi.abi()` argument validation, `ffi.load()` returning the default
  namespace and the missing-declaration error from `ffi.C`.
- The existing `platform` differential case continues to compare the
  os/arch/ABI shape with LuaJIT.  No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **466 FFI test files**, the
LuaJIT guard 37/37, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
`release-check`/`test-dist` clean.  The tarball reports `Luar 0.282.0`.
