# Luar 0.279 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release fixes
the large-call FFI path, makes the differential guard portable across LuaJIT
releases, and repairs the changelog history.

## Highlights

- **Large FFI calls no longer leak on conversion errors.**  Calls with more
  than 8 arguments anchor their argument arrays as Lua userdata, so a
  longjmp from a failed conversion does not leak the arrays; the GC reclaims
  them with the stack.  A second change reuses one heap arena for the
  large-call path.
- **The differential guard is portable again.**  `enum_ops` no longer uses
  the Lua 5.5 `&` operator (the reference LuaJIT 2.1 release parses Lua 5.1
  only), `enum_sign` drops a 32-bit enum cast whose result differs between
  LuaJIT releases (the signed-wrap case stays in `ffi/407_enum_signedness`),
  and the packed by-value calls remain in `ffi/406_packed_by_value` because
  release LuaJIT builds pass packed aggregates with a different ABI.  Both
  the local dev LuaJIT and the Ubuntu 2.1 release now report **36/36**.
- **The `JIT=0` tests are green again.**  `tests/compat/jit_util.lua` skips
  the trace-specific part when the engine is disabled and
  `tests/compat/jit_args.lua` compares `jit.on()` with the engine's initial
  state; `make JIT=0 test` covers 239 files.
- **Changelog history repaired.**  Releases 0.263–0.278 had their entries
  accumulated under `## Unreleased` by the old bump script.  Their sections
  are now restored from the tag snapshots and `doc/release-notes-*` files,
  and 0.279 carries only the changes since 0.278.
- The FFI suite grew with tests 452–460: call-size fuzzing, cdata scalar
  arguments, errno across the 16-argument heap path, `long double`/unsupported
  cdef diagnostics, partial cdef recovery and missing `ffi.C` symbols.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **239 core/JIT test files**, **465 FFI test files**, the
LuaJIT guard 36/36 with both the local LuaJIT and the Ubuntu 2.1 release, the
stock-Lua guard 10/10, the 5000-case cdef fuzzer and a clean ASan/UBSan pass.
The tarball reports `Luar 0.279.0`.

## Known limitations

- The differential guard covers the documented LuaJIT surface shared by the
  supported release versions; behaviour that differs between LuaJIT builds is
  covered by Luar unit tests instead.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed aggregates with floating members are rejected by value; pass them
  by pointer.
