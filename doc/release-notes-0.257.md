# Luar 0.257 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
`ffi.array_numbers` and makes int64 iteration cheap.

## Highlights

- **`ffi.array_numbers(a [, count])`.**  A value-only bulk iterator that
  converts every scalar numeric element to a Lua number, including
  8-byte integers.  Signed `int64_t` always fits a Lua integer; unsigned
  `uint64_t` above `math.maxinteger` becomes a Lua float, matching
  `tonumber`; `_Bool` is rejected because `tonumber(boolean)` is nil.
- **No cdata allocation in the int64 fast path.**  The VM's
  `OP_TFORCALL` inline path recognizes the `array_numbers` closure and
  reads signed/unsigned 8-byte values directly.  On 1M `int64_t` a sum is
  ~9.0 ms versus ~463.5 ms for `array_values` plus a `tonumber` per
  element.
- **Product effect (scratch luatorch patch).**  On a 1M int64 tensor
  `iter` drops from 577.8 to 10.0 ms (~58x) and `totable` from 509.4 to
  19.6 ms (~26x).  The float32/float64/int32 patch remains ~13x/14x; see
  `doc/luatorch.md`.
- **Coverage.**  `tests/ffi/315_array_bulk.lua` covers signed/unsigned
  int64 numbers and the bool rejection; `tests/ffi/320_bulk_fuzz.lua`
  covers `array_numbers` across its randomized types.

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

Local results: 233 core test files, 317 FFI test files, the official Lua
5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer,
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14.
The release tarball reports `Luar 0.257.0`.

## Known limitations

- `array_numbers` rejects `_Bool`; use `array_values`/`array_totable` for
  boolean arrays.
- `array_values`/`array_iter` on int64 still return cdata scalars (only
  `array_numbers` and int64 index-only are cdata-free).
- The luatorch patch is consumer-side and not applied upstream; it also
  skips `canonical_double` for ordinary values, so non-canonical NaN
  payloads are preserved (wrap NaNs if bit-exact canonicalisation matters).
- Generic TFOR roots, Lua-to-Lua call inlining and arbitrary C iterators
  remain future work; this is an additive bulk path.
