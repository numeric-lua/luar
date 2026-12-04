# Luar 0.295 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
metatype constructor and finalizer coverage to the FFI suite.

## Highlights

- **`tests/ffi/475_ffi_metatype_ctor_gc.lua`** pins metatype `__new`
  constructors: the handler receives the `CType` object and the original
  arguments, fills defaults for missing arguments through `ffi.new` (which
  bypasses `__new`), and propagates errors to the caller.  It also pins the
  default metatype `__gc` finalizer: exactly one run per collected object
  after two explicit `collectgarbage("collect")` passes, no run while an
  object is live, and no second run after release.
- The new `metatype_ctor_gc` differential case compares the same sequence
  with LuaJIT against both reference builds — the local development build and
  the Ubuntu 2.1 release — **50/50** each.  Finalizer assertions use
  per-object counts, so collection order is not observed.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **479 FFI test files**, the
LuaJIT guard 50/50 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.295.0`.

## Known limitations

- Finalizer coverage asserts counts after explicit collection only; it does
  not assert when an incremental GC cycle or collection order would run a
  finalizer.
- The differential case uses only the default metatype finalizer; overriding
  it with `ffi.gc`, which the unit suite already covers, is not compared
  again.
- Tests-only release; no runtime semantics changed.
