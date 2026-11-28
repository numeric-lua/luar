# Luar 0.243 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
bulk array helpers to the FFI for the numeric ecosystem and closes the
release-tooling gaps found in the 0.242 cycle.

## Highlights

- **Bulk FFI array access.**  `ffi.array_totable(a [, count])` materialises
  a cdata array or pointer as a Lua table in one C pass, and
  `ffi.array_iter(a [, count])` returns a generic-for iterator over the
  same data.  Bool, enum, 1/2/4-byte integer and float/double elements
  convert exactly like a normal FFI read; 8-byte integers keep their cdata
  scalar; struct, pointer and function elements are rejected.  Arrays
  default to their length, pointers require an explicit count, and the
  iterator keeps its source alive through a GC cycle.  On a 1M-element
  float32 luatorch tensor, `array_iter` sums in 39.6 ms versus 288.6 ms for
  `tensor:iter`, and `array_totable` materialises in 5.65 ms versus
  297.1 ms for `tensor:totable` (7.3x and 52x).  Direct numeric loops
  remain faster under J2; the helpers target iterator and bulk-copy paths.
- **Release tooling.**  `make release-check` (`tools/release-check.sh`)
  validates every current-version site, the version macros, the
  release-notes file, the upstream baseline and the clean tree before a
  tag; CI runs it in the ABI/upstream job.  `tests/upstream/run.sh` now
  preserves the current `WITH_FFI`/`WITH_JIT` stamps instead of rebuilding
  an FFI tree as `WITH_FFI=0`.  `doc/release-process.md` records the full
  release sequence and its gotchas.
- **Consumer coverage.**  `tests/consumer/luatorch.lua` now also
  materialises a real tensor's float32 storage with the bulk helpers, on
  top of the full luatorch 0.34 layer and direct `lt_tensor` ABI checks.

## Verification

```sh
make test
make WITH_FFI=1 test
make JIT=0 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-shared
tests/upstream/run.sh --jobs 4
make WITH_FFI=1 test-asan
make bench-gate
tools/upstream-check.sh
make release-check
make test-dist
```

Local results: 233 core test files, 312 FFI test files, the official
suite 31/31 with canonical PASS, the 5000-case cdef fuzzer, ASan/UBSan
clean, and the benchmark gate 14/14 (`object/metatable` 0.02x,
`numeric/int_sum` 0.11x, `table/array` 0.12x).  The release tarball is
built from the tagged commit and reports `Luar 0.243.0`.

## Known limitations

- `ffi.array_totable`/`ffi.array_iter` accept numeric-like element types
  only.  Struct, pointer and function elements are rejected; 8-byte
  integer elements are boxed as cdata per value.  Pointers require a
  caller-supplied count and the caller owns the pointed memory.
- The helpers are useful for iterator/`totable` code; they do not replace
  direct indexing in numeric loops, where J2 remains faster.
- Adopting the bulk helpers in luatorch's `iter`/`totable` is a consumer
  change; Luar does not modify the sibling project.
- Lua-level tensor iteration in luatorch remains 20-130x slower than
  LuaJIT until generic-for/call tracing lands.  FFI pointer reads are
  already traceable under `ir=1`; the missing pieces are `OP_TFORLOOP`
  roots and Lua-to-Lua call inlining.
- Call-heavy interpreted loops still pay the per-backedge JIT check
  (`string/format` ~1.24x, `coroutine/ping_pong` ~1.27x, `numeric/fib`
  ~1.17x relative to stock Lua).
