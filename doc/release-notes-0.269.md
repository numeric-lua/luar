# Luar 0.269 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
avoids rebuilding the libffi interface for repeated variadic calls.

## Highlights

- **Variadic `ffi_cif` cache.**  Each function type remembers the last
  variadic argument shape; when every argument type is a static libffi
  descriptor (integers, floats, pointers and strings), repeated
  `snprintf`/`printf`-style calls skip `ffi_prep_cif_var`.  A different shape
  replaces the entry, and shapes needing temporary aggregate types keep the
  uncached path.
- `ffi/404_vararg_cif_cache` switches shapes A/B/A and then replaces the
  cache eight times on one `snprintf`, checking the formatted text and the
  return value every time.
- `bench/bench.lua` gains `j4/ffi_vararg_snprintf`; the cache removes roughly
  8-10% of a mixed variadic call in the local A/B run.
- Everything from 0.268 remains: float32 and string-parsing direct calls,
  the pointer-form matrix, the heap-corruption fix and the `ffi.C` cache.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **441 FFI test files**, the
LuaJIT guard 29/29, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.269.0`.

## Known limitations

- The variadic cache is single-entry per function type and only stores
  static argument descriptors; aggregate varargs still prepare a fresh cif.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
