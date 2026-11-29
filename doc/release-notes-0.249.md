# Luar 0.249 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
reduces the per-element cost of the additive `ffi.array_iter` helper.

## Highlights

- **One state object instead of eight upvalues.**  `ffi.array_iter` keeps
  its base pointer, count, index, element type/size and FFI state in a
  single userdata upvalue; the source cdata remains the second upvalue so
  the array is kept alive.  The iterator closure and its observable
  protocol are unchanged.
- **Measured effect.**  A 1M-element float32 sum drops from 36.1 to
  19.7 ms (~20 ns/element, 1.8x) on the development host.  The iterator is
  now ~7x faster than luatorch's `tensor:iter` on the same data;
  `ffi.array_totable` is unchanged at ~9 ms (and ~5.7 ms for a 1M table
  without the source setup).
- **Coverage.**  `tests/ffi/315_array_bulk.lua` now also checks direct
  manual iteration, two independent iterators over the same array and the
  exhausted-iterator return count, in addition to the existing array/
  pointer/VLA/int64/lifetime/error cases.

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
The release tarball reports `Luar 0.249.0`.

## Known limitations

- `ffi.array_iter` remains a C closure call per element; for plain arrays
  a J2-compiled direct-index loop is still faster (~1.7 ns).  The helper
  targets the iterator/`totable` patterns that cannot be JIT-compiled
  (`doc/jit-design.md` §13).
- `ffi.array_totable` still builds a Lua table element by element; large
  tables are memory-bound and unchanged by this release.
- Generic-for roots and Lua-to-Lua call inlining remain the next product
  gap for luatorch; the wrapper/index/field fast paths and this iterator
  are additive improvements, not TFOR parity.
