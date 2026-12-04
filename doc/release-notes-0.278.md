# Luar 0.278 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
aligns the `jit` control functions' argument acceptance with LuaJIT.

## Highlights

- **`jit.on` / `jit.off`** accept no argument or a function; other values
  (`true`, numbers, tables) now raise an error instead of being ignored.
- **`jit.flush`** accepts no argument, a number or a function; strings and
  booleans now raise an error instead of being silently ignored.
- A function argument is accepted for LuaJIT call compatibility, but Luar
  applies the toggle/flush globally — it does not scope the operation to one
  function.  `doc/compatibility.md` says so in both rows.
- New `jit_args` differential case compares the acceptance matrix with LuaJIT
  (**36/36**) and `tests/compat/jit_args.lua` pins the errors, the global
  toggle and the restored state.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **239 core/JIT test files**, **444 FFI test files**, the
LuaJIT guard 36/36, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.278.0`.

## Known limitations

- Function-scoped `jit.on`/`jit.off`/`jit.flush` behaves globally; there is
  no per-function or per-trace scope yet.
- `jit.dump` modes are the documented `"t"`/`"i"` subset (LuaJIT's full mode
  string and file/function arguments are not implemented).
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed aggregates with floating members are rejected by value; pass them
  by pointer.
