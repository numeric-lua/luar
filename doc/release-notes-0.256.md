# Luar 0.256 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
moves the bulk-iterator TFORCALL fast path into the VM for every scalar
element kind.

## Highlights

- **Inline state reads for bulk iterators.**  `OP_TFORCALL` now recognizes
  the `ffi.array_values`/`ffi.array_iter` closures and reads the array
  state directly for `_Bool`, enum, 1/2/4-byte integer and float/double
  elements.  This removes the cross-TU FFI hook call and covers the
  index-only form; int64 index-only is also inline because it needs no
  cdata.  Int64 values and active call/return debug hooks keep the regular
  path.
- **Measured effect (1M).**  Float32 `array_values` 10.3 -> 9.3 ms and
  `array_iter` 10.6 -> 9.4 ms; int32 index-only 8.2 -> 7.3 ms and
  index+value 15.7 -> 11.3 ms (28%).  The int32 index-only gap versus the
  previous release is smaller because the earlier run included the
  already-shipped index-only hook.
- **Coverage.**  The new `tests/ffi/320_bulk_fuzz.lua` covers 120
  deterministic randomized trials over int32/double/float/bool/int64,
  arrays/pointers, prefixes, JIT on/off and GC during iteration.  The
  existing type/tonumber and field tests remain.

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

Local results: 233 core test files, **317 FFI test files**, the official Lua
5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer,
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14.
The release tarball reports `Luar 0.256.0`.

## Known limitations

- Int64 values still go through the regular C call (they need a fresh cdata
  allocation); only int64 index-only is inline.
- A call/return debug hook forces the regular path so hooks still see the
  iterator.
- This remains specific to Luar's bulk iterators, not a general TFOR trace;
  arbitrary C/Lua iterators and luatorch's `next_value`/`reader` chain are
  unchanged (`doc/jit-design.md` §13.1).
