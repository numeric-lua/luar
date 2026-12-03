# Luar 0.268 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
32-bit float and string-parsing shapes to the direct scalar call path.

## Highlights

- **`float` arguments and returns** (`sqrtf`, `fabsf` and user functions like
  `float f(float, float)`) now bypass libffi on x86-64, using exact-width
  `float` prototypes and the cached scalar signature.
- **String parsing** (`strtod`, `strtol`, `strtoll`) runs directly too: the
  two-pointer `strtod` shape and the pointer/pointer/int `strtol`/`strtoll`
  shape were added to the matrix.
- Lua strings passed as `const char *` and character-like cdata pointers stay
  on the fast conversion path; aggregate, variadic and unusual shapes keep
  the libffi path.
- `ffi/403_fast_scalar_calls` covers the new forms, and `libc_scalar` keeps
  29/29 parity with LuaJIT.
- Everything from 0.267 remains: the pointer-form matrix, the heap-corruption
  fix, the four-slot `ffi.C` cache and the direct 0-3 argument calls.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **440 FFI test files**, the
LuaJIT guard 29/29, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.268.0`.

## Known limitations

- The direct call path is x86-64 only; other ABIs keep the libffi path.
- Aggregates, variadic and unusual mixed shapes always use libffi.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
