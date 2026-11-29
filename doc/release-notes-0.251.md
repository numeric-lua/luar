# Luar 0.251 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
the value-only bulk iterator for the common `for v in ...` pattern.

## Highlights

- **`ffi.array_values(a [, count])`.**  Same cdata array/pointer rules,
  element conversions and source-lifetime retention as `ffi.array_iter`,
  but the closure yields only the value.  It is intended for `for v in
  ffi.array_values(t) do ... end`, including `luatorch`-style iteration
  that does not need the index.  A `false` element does not stop the loop;
  only the end of the range does.
- **Measured effect.**  On 1M float32 the value-only iterator sums in
  17.6 ms (~17.6 ns/element) versus 19.8 ms for `array_iter`, and ~7.8x
  faster than luatorch's `tensor:iter` on the same data.  It shares the
  single-state implementation and keeps the source alive.
- **Coverage.**  `tests/ffi/315_array_bulk.lua` covers values over arrays,
  pointers and booleans, empty ranges, one-result manual calls,
  exhaustion and the pointer-count error.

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
The release tarball reports `Luar 0.251.0`.

## Known limitations

- `ffi.array_values` is still a C closure call per element; a J2-compiled
  direct-index loop remains faster for plain arrays.  It targets the
  iterator patterns that cannot be traced through `TFORLOOP`.
- `array_values` returns one value per call, so a caller that manually
  invokes the iterator cannot distinguish "one value" from the generic-for
  control protocol; use it in a generic `for`.
- Generic-for roots and Lua-to-Lua call inlining remain the next product
  gap for luatorch (`doc/jit-design.md` §13).
