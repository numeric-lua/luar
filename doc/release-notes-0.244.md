# Luar 0.244 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
removes the FFI `__index` call from successful numeric cdata array and
pointer reads.

## Highlights

- **Numeric cdata reads bypass `__index`.**  A narrow VM hook handles a
  successful scalar read from an FFI cdata array or pointer with an
  integer key: `_Bool`, enum, 1/2/4-byte integer and 4/8-byte float
  elements are stored directly.  Out-of-bounds and NULL indexes, 8-byte
  integers, aggregates, metatypes, callback cdata and non-cdata userdata
  stay on the regular `cdata_index` path, so values, fallbacks and error
  messages are unchanged.
- **Measured effect.**  On 1M elements an interpreted `int32_t` sum drops
  from 120.4 to 25.3 ms (4.8x) and a `double` sum from 116.8 to 21.2 ms
  (5.5x).  On the real luatorch 0.34 tensor, `tensor:iter` drops from
  292.8 to 182.1 ms and `tensor:totable` from 292.7 to 184.4 ms (1.6x
  each); direct `p[i]` over the tensor storage drops from 134.8 to
  36.2 ms (3.7x).  Simple J2-compiled array loops already read at ~1.7 ns
  and are unchanged.
- **Fallback coverage.**  `tests/ffi/316_cdata_fast_index.lua` covers
  narrow/unsigned/float/double/bool/enum elements, pointers, the int64 and
  aggregate fallbacks, bounds/NULL errors, metatypes and writes.  The
  regular FFI suite, the stub build, the JIT=0 FFI build and ASan/UBSan are
  green.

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

Local results: 233 core test files, 313 FFI test files, the official Lua
5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer,
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14
(`object/metatable` 0.02x, `numeric/int_sum` 0.11x, `table/array` 0.11x).
The release tarball reports `Luar 0.244.0`.

## Known limitations

- The fast path is read-only.  Numeric cdata array/pointer writes still go
  through `cdata_index`/`ffi_convert`; a symmetric write hook is future
  work.
- 8-byte integer elements remain cdata scalars and fall back to the regular
  read path, as do structs, pointers, arrays and metatype numeric indexes.
- Lua-level tensor iteration in luatorch remains far from LuaJIT parity:
  the fast path improves it 1.6x, but generic-for roots and Lua-to-Lua call
  inlining are still required.  See `doc/jit-design.md` §13.
- Call-heavy interpreted loops still pay the per-backedge JIT check
  (`string/format` ~1.27x, `coroutine/ping_pong` ~1.28x, `numeric/fib`
  ~1.14x relative to stock Lua).
