# Luar 0.266 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
bypasses libffi for the common scalar C calls.

## Highlights

- **Direct scalar calls on x86-64.**  The interpreter now calls 0-3 argument
  prototypes with integer, double or pointer arguments and a scalar return
  directly, instead of entering libffi.  Aggregates, variadics, mixed shapes
  and other ABIs keep the libffi path.  A hoisted interpreted call drops from
  ~200 ns to **~73 ns**; `ffi.C.NAME` lookups drop to ~130 ns (from ~235 ns).
- **Leaner `__call`.**  The cdata `__call` metamethod no longer revalidates
  the cdata userdata and reuses the state cached in the cdata; numeric and
  boolean arguments skip the generic conversion machinery, with boolean
  arguments keeping the truthiness rule (`0.5` is true, matching
  `ffi_convert`).
- **New parity guard.**  `tests/diff-ffi/cases/libc_scalar.lua` compares
  `abs`/`labs`/`sqrt`/`pow`/`fma`/`strlen`/`strcmp`/`strncmp`/`memcmp`/
  `atoi`/`atof`/`getpid`/`srand`/`rand` against LuaJIT: 29/29 cases match.
- Everything from 0.265 remains: the four-slot `ffi.C` symbol cache and the
  scalar fast path.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **440 FFI test files**, the
LuaJIT guard 29/29, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
the new `ffi/403_fast_scalar_calls` test.  The tarball reports
`Luar 0.266.0`.

## Known limitations

- The direct call path is x86-64 only; other ABIs keep the libffi path.
- Aggregates, variadic and mixed integer/double shapes always use libffi.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
