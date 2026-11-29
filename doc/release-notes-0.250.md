# Luar 0.250 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
trims the FFI `type`/`tonumber` wrappers further.

## Highlights

- **One value inspection, no redundant cdata work.**  Both wrappers now
  call `lua_type` once; the heavier cdata header/metatable check only runs
  when the value is actually a userdata.  Non-userdata values go straight
  to the builtin fast path, and a non-builtin override still gets the
  original call.
- **Measured effect.**  1M calls: `type` drops from 52.3 to 43.9 ms,
  `tonumber` on numbers from ~40 to ~37 ms.  On the real luatorch tensor,
  `tensor:iter`/`totable` drop from 138.7/144.8 ms to 133.7/137.2 ms on
  top of the earlier index/field/wrapper fast paths.  Cdata `tonumber` and
  all observable values/errors are unchanged.
- **Coverage.**  The existing `tests/ffi/319_ffi_type_tonumber.lua` and
  `tests/ffi/09_format.lua` cover type/tonumber/format values, cdata,
  errors, bases and overrides; no new public surface was added.

## Verification

```sh
make test
make WITH_FFI=1 test
make JIT=0 WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-shared
tests/upstream/run.sh --jobs 4
make WITH_FFI=1 test-asan
make bench-gate
tools/upstream-check.sh
make release-check
make test-dist
```

Local results: 233 core test files, 316 FFI test files, the official Lua
5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer,
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14.
The release tarball reports `Luar 0.250.0`.

## Known limitations

- The wrappers still pay a C function call plus a string push per `type`
  call; this release removes redundant cdata checks, not the call itself.
- `tonumber` with a base argument and numeric cdata stay on the original
  path.
- Lua-level tensor iteration still needs generic-for roots and Lua-to-Lua
  call inlining (`doc/jit-design.md` §13); these wrapper trims are additive
  and improve the real `tensor:iter`/`totable` only a few percent.
