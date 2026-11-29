# Luar 0.248 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
removes the wrapper round trip from `string.format` when it is still the
base builtin.

## Highlights

- **Direct builtin call after the cdata rewrite.**  The FFI wrapper scans
  the format string and arguments as before, rewrites numeric cdata for
  `%d`/`%i`/`%o`/`%u`/`%x`/`%X` and `%s`/`%q`, then calls the base
  formatter directly instead of `lua_call`ing the saved original.  A
  non-builtin `string.format` override keeps the old path.
- **Measured effect.**  The 50,000-call `string/format` gate workload drops
  from 35.2 to 30.7 ms (~13%); the gate ratio improves from ~1.25x to
  ~1.09x versus stock Lua.  The cdata format tests and luatorch's formatting
  paths are unchanged.
- **Error messages.**  Argument errors now name `format` instead of `?`,
  matching stock Lua.  This is the only observable change for the builtin
  path; the wrapper's cdata semantics are unchanged.
- **Coverage.**  `tests/ffi/09_format.lua` keeps all cdata conversion
  cases and now checks the stock `format` error name.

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
(`object/metatable` 0.02x, `numeric/int_sum` 0.11x, `table/array` 0.11x,
`string/format` 1.09x).
The release tarball reports `Luar 0.248.0`.

## Known limitations

- Only the builtin `string.format` takes the direct path; an override at
  FFI install time keeps the `lua_call` path.
- The wrapper still scans the format string and arguments for cdata; the
  gain is the call/registry round trip, not format parsing.
- Lua-level tensor iteration still needs generic-for roots and Lua-to-Lua
  call inlining (`doc/jit-design.md` §13); the wrapper/index/field fast
  paths improved `tensor:iter` from ~293 ms to ~137 ms but not to LuaJIT
  parity.
- Call-heavy interpreted loops still pay the per-backedge JIT check;
  `string/format` is now ~1.09x, `coroutine/ping_pong` ~1.27x, `numeric/fib`
  ~1.19x relative to stock Lua.
