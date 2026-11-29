# Luar 0.252 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
the first narrow TFOR fast path: `OP_TFORCALL` recognizes Luar's bulk array
iterators.

## Highlights

- **Direct TFORCALL result slots for bulk iterators.**  The interpreter
  recognizes the `ffi.array_values`/`ffi.array_iter` C closures by function
  pointer and a state magic marker, advances their state and writes the
  generic-for result slots directly.  This avoids `luaD_call` and the Lua
  stack conversion per element; variable counts, `break`, `false` values
  and the index+value protocol are unchanged.
- **Measured effect.**  On 1M float32 `array_values` sums in 10.2 ms (from
  17.6 ms, 1.7x) and `array_iter` in 10.5 ms (from 19.8 ms, 1.9x), about
  10 ns/element and ~13x faster than luatorch's `tensor:iter` on the same
  data.
- **Scoped fallback.**  This is not a generic TFOR trace: 8-byte elements
  need a cdata allocation and use the regular C call, as do all other
  iterators.  An active call/return debug hook also forces the regular
  call, so `debug.sethook` still sees the iterator.  Manual iteration is
  untouched.
- **Coverage.**  `tests/ffi/315_array_bulk.lua` adds one/two/three-variable
  loops, break, int64 fallback and the debug-hook fallback.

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
The release tarball reports `Luar 0.252.0`.

## Known limitations

- The fast path is specific to Luar's bulk iterators.  It does not trace
  arbitrary C iterators, Lua closures, `pairs`/`ipairs`, or luatorch's
  `next_value`/`reader` chain; the J4 TFOR/CALLEXIT work remains the
  general solution (`doc/jit-design.md` §13.1).
- 8-byte elements and call/return debug hooks fall back to the regular
  `luaD_call` path.
- Direct J2-compiled indexing is still faster (~1.7 ns/element) for plain
  numeric arrays; the bulk iterators target materialisation and generic-for
  patterns.
