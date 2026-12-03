# Luar 0.262 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
finishes the FFI array helpers, aligns variable arguments with LuaJIT, and
brings trace start/stop events to `jit.attach`.

## Highlights

- **Variadic calls follow LuaJIT's number promotion.**  Every Lua number in
  the variable part becomes a `double`; Lua 5.5 integers are no longer passed
  as `int`.  `snprintf("%.1f", 1)` now prints `1.0` instead of reading a
  garbage double, and integer variadic slots need an explicit `ffi.cast`,
  exactly as on LuaJIT.
- **Trace events for `jit.attach`.**  `jit.attach(fn, "trace")` delivers
  `start` events for recorded traces through a bounded per-state ring drained
  at safe points (the next hotloop entry, or a `jit.status`/`jit.stats`/
  `jit.traces`/`jit.flush` call).  `jit.flush` delivers one `stop` event per
  released trace.  Callbacks may flush or disable the JIT while draining;
  `record` still fails explicitly and `abort` is not delivered.
- **Implicit C callbacks.**  Passing a Lua function where a C function
  pointer is expected creates a callback for the duration of the call, and
  `ffi.cast` to a function-pointer type returns the callback cdata, matching
  LuaJIT.  Variadic and function-type conversions still fail explicitly.
- **FFI array helpers are complete.**  `ffi.array_fill` accepts signed
  destination and source steps, negative-step default offsets, table, string
  and cdata sources with metatable-aware reads, range/overflow validation and
  single-element fast paths; `ffi.array_string`/`ffi.array_cstring` accept
  bounded offsets and steps; `ffi.array_iter`, `ffi.array_values`,
  `ffi.array_numbers`, `ffi.array_totable` and `ffi.array_number_table`
  accept strided and reversed iteration.
- **J4 TFOR** accepts index-only `ffi.array_iter` loops over `_Bool` and the
  remaining integer widths.
- Everything from 0.261 remains: unsigned `uint64_t` TFOR checks, the
  width-guarded trace reuse, and the consumer-side luatorch patch.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-shared
tests/upstream/run.sh --offline --jobs 4
make bench-gate
tools/upstream-check.sh
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **438 FFI test files**, the
LuaJIT differential guard 28/28 and the stock-Lua guard 10/10, the official
Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer, the
shared-library checks and the benchmark gate 14/14.  The tarball reports
`Luar 0.262.0`.

## Known limitations

- `jit.attach` still rejects `record` and does not deliver `abort`; ADR 0005
  records the design constraints.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
- FFI calls are not inlined by the JIT yet (ADR 0002, milestone T3): expect
  roughly 200 ns per hoisted scalar call in the interpreter and ~37 ns in a
  recorded J4 loop, against ~3 ns for LuaJIT-compiled calls.  Hoist
  `ffi.C.NAME` out of hot loops.
- Union-by-value FFI on macOS ARM64 remains unsupported (see
  `doc/testing.md`).
