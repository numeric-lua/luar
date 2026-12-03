# Luar 0.272 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
corrects a documented packed-aggregate limitation and adds parity coverage
for it.

## Highlights

- **The "packed struct by value crashes" limitation was a test bug.**  The
  earlier differential case declared the packed struct without the
  `#pragma pack` used by the C helper, so the two layouts disagreed and the
  call was undefined behaviour — for LuaJIT as much as for Luar.  With the
  matching pragma, integer-only packed aggregates by value work in both
  runtimes.
- New `packed_by_value` differential case covers `struct { char c; int i; }`
  and `struct { char a; short b; int c; }` by value, including mutation
  checks: **30/30 cases identical to LuaJIT**.
- Packed aggregates containing floating members are rejected with a clear
  layout error instead of crashing (`ffi/406_packed_by_value`); LuaJIT
  accepts some of those shapes, so they are documented as pass-by-pointer
  only.
- `doc/compatibility.md` and `doc/ffi.md` now state the real matrix: integer
  packed by value is supported when the cdef pragma matches the callee, and
  floating packed members are the actual limitation.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **443 FFI test files**, the
LuaJIT guard 30/30, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.272.0`.

## Known limitations

- Packed aggregates with floating members are rejected by value; pass them
  by pointer.  A cdef whose pack pragma differs from the callee is
  undefined behaviour everywhere.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
