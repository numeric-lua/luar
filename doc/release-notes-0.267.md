# Luar 0.267 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
widens the direct scalar call matrix and fixes a heap-corrupting pointer
conversion found while testing it.

## Highlights

- **More shapes bypass libffi on x86-64.**  The interpreter now calls the
  three-argument pointer forms (`memset`, `memcpy`, `strncpy`, `read`,
  `write`), mixed `double`+`int` (`ldexp`), pointer+int (`access`) and Lua
  strings passed as `const char *` directly.  Aggregates, variadics, mixed
  shapes and other ABIs keep the libffi path.
- **Heap-corruption fix.**  A cdata pointer argument was converted to the
  address of the inline value instead of its stored pointer (`v.p`), so a
  call like `memset(ptr, ...)` wrote over the cdata userdata.  ASan caught it
  immediately; the pointer and aggregate cases are now split and the full
  ASan/UBSan suite passes.
- `ffi/403_fast_scalar_calls` covers the new shapes (including a `pipe`
  round-trip through `write`/`read`) and `libc_scalar` keeps 29/29 parity
  with LuaJIT.
- Everything from 0.266 remains: direct 0-2 argument scalar calls, the
  four-slot `ffi.C` cache and the `ffi.C` fast path.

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
a clean ASan/UBSan pass.  The tarball reports `Luar 0.267.0`.

## Known limitations

- The direct call path is x86-64 only; other ABIs keep the libffi path.
- Aggregates, variadic and other mixed shapes always use libffi.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
