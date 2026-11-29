# Luar 0.247 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
speeds up the FFI `type`/`tonumber` wrappers when the globals are still the
base library builtins.

## Highlights

- **`type` skips the original `lua_call`.**  After the cdata check it uses
  `luaL_typename` directly when the global captured at FFI install time is
  the base `type`.  Every standard Lua type, cdata and ctype keeps the same
  result and error message.
- **`tonumber` fast path.**  With one argument it returns a number
  unchanged and parses strings with `lua_stringtonumber`; invalid strings
  and non-number/string values yield `nil` as before.  Base/extra
  arguments, numeric cdata and non-builtin overrides keep the original
  path, so error messages and user wrappers are preserved.
- **Measured effect.**  1M calls: `type` 84.2 -> 47.2 ms (1.8x),
  `tonumber` on numbers 108.6 -> 39.7 ms (2.7x), on strings 112.2 ->
  49.5 ms (2.3x).  On the real luatorch tensor, `tensor:iter`/`totable`
  drop further from 175.1/185.8 ms to 136.9/144.3 ms (1.28x each).  Cdata
  `tonumber` is unchanged.
- **Coverage.**  `tests/ffi/319_ffi_type_tonumber.lua` covers every
  standard `type` result, cdata/ctype, one-argument conversions, bases,
  extra arguments, no-argument errors and numeric cdata.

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
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14
(`object/metatable` 0.02x, `numeric/int_sum` 0.11x, `table/array` 0.11x).
The release tarball reports `Luar 0.247.0`.

## Known limitations

- The fast paths require the globals to be the builtins at FFI install
  time; a user override keeps the original `lua_call` path.
- `tonumber` with a base argument and numeric cdata stay on the original
  path; the latter still goes through the FFI conversion.
- Lua-level tensor iteration still needs generic-for roots and Lua-to-Lua
  call inlining.  The wrapper/index/field fast paths have improved the real
  luatorch `tensor:iter` from ~293 ms to ~137 ms (2.1x) but not to LuaJIT
  parity (`doc/jit-design.md` §13).
- Call-heavy interpreted loops still pay the per-backedge JIT check
  (`string/format` ~1.25x, `coroutine/ping_pong` ~1.27x, `numeric/fib`
  ~1.19x relative to stock Lua).
