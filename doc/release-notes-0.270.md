# Luar 0.270 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the `ffi.C` fast path to constants and trims the cdata index path.

## Highlights

- **Constant cache.**  Integer enum values and `#define` constants share the
  four-slot per-library cache with function symbols, so repeated
  `ffi.C.CONST` reads skip the declaration-table lookup: ~160 ns down to
  ~66 ns in the local A/B run.
- **Leaner cdata indexing.**  `__index`/`__newindex` no longer revalidate the
  cdata userdata (the metamethod is installed on that userdata's own
  metatable) or look up the FFI state, and integer array indices take a
  direct conversion path.
- `ffi/405_c_const_cache` covers constants alone, alternating constants and a
  function through the same four slots, repeated function identity, and the
  missing-declaration error; `libc_scalar` compares enum constants against
  LuaJIT (29/29).
- Everything from 0.269 remains: the variadic `ffi_cif` cache, the direct
  scalar call matrix, float parsing and the pointer fixes.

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
a clean ASan/UBSan pass.  The tarball reports `Luar 0.270.0`.

## Known limitations

- The cache holds four entries per library and only integer constants; on
  more than four hot names the declaration table is consulted again.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
