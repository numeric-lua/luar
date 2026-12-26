# Luar 0.332 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release fixes
embedded NUL handling in callback error strings and adds a large batch of
packed-callback regression coverage.

## Highlights

- **Callback error NUL preservation.**  `ffi.callback_error()` now preserves
  embedded NUL bytes in error strings raised by callbacks, for the direct,
  packed and C-invoked paths, instead of truncating at the first NUL.
- **Coverage.**  The accumulated test batch adds tests for scalar plus three
  packed callback returns across integer, float, bool, pointer, string, enum
  and void shapes, `ffi.errno` propagation from three-packed callbacks,
  recursive and active callback `set`/free guards, non-string callback errors,
  and embedded-NUL error edges.

## Verification

Local results: `make test` passes 530 test files with 0 failures and the
differential suite reports 10 cases identical to stock Lua.
`tools/release-check.sh` passes all 30 checks.

## Known limitations

- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
