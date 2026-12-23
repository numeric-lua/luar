# Luar 0.331 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends FFI packed-callback direct calls and rejects NULL function-pointer
calls, with broad FFI/`jit` regression coverage.

## Highlights

- **Packed callback direct calls.**  Direct Lua calls to packed-argument
  callbacks with multiple packed arguments now support `void` returns (with
  error containment) instead of failing with a packed-layout error, and
  accept pointer and function-pointer return types; erroring receivers
  return NULL.
- **NULL function pointers.**  Calling a NULL function pointer cdata now
  raises `ffi: attempt to call a NULL function pointer` instead of
  crashing.
- **Coverage.**  The accumulated test batch adds packed-callback `ffi.errno`
  and self-free cases across integer, float, bool, pointer, and enum
  argument shapes.

## Verification

Local results: `make test` passes 293 test files with 0 failures and the
differential suite reports 10 cases identical to stock Lua.
`tools/release-check.sh` passes all 30 checks.

## Known limitations

- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
