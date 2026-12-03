# Luar 0.264 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release cuts
the cost of repeated `ffi.C` symbol lookups.

## Highlights

- **A per-library last-symbol cache.**  Each `ffi.C`/`ffi.load` namespace
  remembers the last resolved function cdata and its name; the `__index`
  metamethod now returns it directly instead of walking the declaration table
  again.  The metamethod also no longer revalidates the library userdata on
  every access, since it is installed on that userdata's own metatable.
- Repeated `ffi.C.NAME` reads drop from **~460 ns to ~250 ns** in
  `bench/bench.lua`, while a hoisted call remains ~40 ns inside a J4 loop and
  ~200 ns interpreted.  The first lookup of a different symbol still walks
  the table, and the cache is single-entry per library.
- Everything from 0.263 remains: `abort` events for rejected trace
  recordings, `start`/`stop` events, implicit C callbacks and the
  LuaJIT-compatible variadic number promotion.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **439 FFI test files**, the
LuaJIT guard 28/28, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
the new `ffi/402_c_symbol_cache` test.  The tarball reports `Luar 0.264.0`.

## Known limitations

- The symbol cache holds one entry per library; alternating between several
  hot symbols still walks the declaration table.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`, and `abort` does not carry function/PC.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
