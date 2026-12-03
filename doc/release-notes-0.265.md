# Luar 0.265 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the `ffi.C` fast path to several symbols and to scalar call setup.

## Highlights

- **Four symbol slots per library.**  `ffi.C` and every `ffi.load` namespace
  cache up to four resolved function cdata objects, so alternating hot
  symbols (`strlen`/`free`, `abs`/`getpid`) stay on the fast path instead of
  falling back to the declaration-table walk on every switch.
- **Scalar calls skip libffi type construction.**  When the fixed scalar
  signature is already cached, the call reuses the cached `ffi_cif` and
  argument/return `ffi_type`s instead of rebuilding them per call.
- Repeated `ffi.C.NAME` reads drop from ~460 ns to ~235 ns in
  `bench/bench.lua`; the new alternating benchmark is ~320 ns per iteration
  (two lookups), and hoisted calls remain ~35 ns inside a J4 loop.
- Everything from 0.264 remains: the single-entry cache became this
  multi-entry version, `abort` trace events, and the FFI array helpers.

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
the extended `ffi/402_c_symbol_cache` test.  The tarball reports
`Luar 0.265.0`.

## Known limitations

- The cache has four slots; alternating more than four hot symbols still
  walks the declaration table.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`, and `abort` does not carry function/PC.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
