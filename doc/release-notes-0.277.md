# Luar 0.277 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the `jit.util` subset with bytecode and upvalue introspection.

## Highlights

- **`jit.util.funcbc(f, pc)`** returns the raw Lua 5.5 bytecode word for a
  0-based instruction index, followed by a `0` machine-code placeholder
  (LuaJIT's second value is an mcode address, which Luar does not expose).
  Out-of-range indices return no values, and C functions are rejected, as in
  LuaJIT.
- **`jit.util.funcuvname(f, slot)`** returns the 0-based upvalue name; a
  missing slot returns no values, and C functions are rejected.
- The `jit_util` differential case now compares these shapes (return counts,
  first/second value types, upvalue names) and still matches LuaJIT 35/35;
  `tests/compat/jit_util.lua` covers the values, the zero-value cases and the
  error paths.
- `doc/compatibility.md` lists `funcbc`/`funcuvname` in the partial
  `jit.util` row.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **238 core/JIT test files**, **444 FFI test files**, the
LuaJIT guard 35/35, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.277.0`.

## Known limitations

- `funcbc` reports the raw word but no machine-code address; the IR,
  constant-pool and snapshot accessors (`traceir`, `tracek`, `tracesnap`,
  `tracemc`) remain absent.
- `funcinfo` still has no `proto` field.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed aggregates with floating members are rejected by value; pass them
  by pointer.
