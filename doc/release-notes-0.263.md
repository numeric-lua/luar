# Luar 0.263 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
the last common `jit.attach` event: recording aborts.

## Highlights

- **`abort` events for `jit.attach`.**  When a trace snapshot cannot be
  recorded into IR — a rejected recording, or a `TNEW` while the allocator is
  disabled — the trace callback now receives `("abort", trace_number)` through
  the same bounded per-state queue as `start`/`stop`.  Delivery happens at the
  safe points already used by the other events, so a callback may flush or
  disable the JIT while draining.
- `record` still fails explicitly; the remaining recorder abort paths and the
  function/PC arguments are future work recorded in ADR 0005.
- Everything from 0.262 remains: trace `start`/`stop`, implicit C callbacks,
  the LuaJIT-compatible variadic number promotion, and the completed FFI
  array helpers.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **438 FFI test files**, the
LuaJIT guard 28/28, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
the `jit_attach_trace` event test.  The tarball reports `Luar 0.263.0`.

## Known limitations

- `abort` covers the two IR-recording failure paths; recorder aborts above
  that level and the `func`/`pc` arguments are not delivered.
- `record` is rejected explicitly.
- Packed structs passed by value crash the process, as they do on LuaJIT;
  pass packed structs by pointer.
- JIT-compiled C calls remain future work (ADR 0002/T3); hoist `ffi.C.NAME`
  out of hot loops.
