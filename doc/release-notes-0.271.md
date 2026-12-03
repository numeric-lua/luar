# Luar 0.271 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
keeps several variadic call shapes cached at once.

## Highlights

- **Four variadic `ffi_cif` shapes per function type.**  The single-entry
  cache from 0.269 now holds four shapes and replaces them round-robin.
  Alternating `snprintf`/`printf` formats no longer pay a fresh
  `ffi_prep_cif_var` on every switch: ~953 ns down to ~822 ns per call in
  the local alternating run.  Shapes needing temporary aggregate types keep
  the uncached path.
- `ffi/404_vararg_cif_cache` now alternates two shapes fifty times (checking
  the formatted text each time) on top of the A/B/A and replacement cases,
  and `bench/bench.lua` gains `j4/ffi_vararg_alternating`.
- Everything from 0.270 remains: the constant cache, the direct scalar call
  matrix, the heap fix and the variadic fast path.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **442 FFI test files**, the
LuaJIT guard 29/29, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.271.0`.

## Known limitations

- Four shapes are cached per function type; more alternating formats fall
  back to a fresh preparation.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
