# Luar 0.274 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
hardens the differential guard and makes one error actionable.

## Highlights

- **Differential guard at 34 cases.**  New cases compare enum comparisons,
  arithmetic, struct fields, bitfields, callbacks and varargs; `ffi.new`
  initializer tables (sequences, explicit keys, nested arrays, struct fields,
  VLA initialisers and the overflow error); and cdata scalars in the variadic
  part (enum, bool, float, int64/uint64).  The existing bitfield case now also
  checks out-of-range truncation.  Every case is identical to LuaJIT.
- **Actionable packed error.**  Rejecting a packed aggregate with floating
  members by value now ends with “must be passed by pointer” instead of only
  the field-offset mismatch; `ffi/406_packed_by_value` asserts the hint.
- No runtime semantics changed in this release; the previous enum signedness
  rule and the FFI fast paths are unchanged.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **237 core/JIT test files**, **444 FFI test files**, the
LuaJIT guard 34/34, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.274.0`.

## Known limitations

- The differential guard covers the documented C/LuaJIT surface; undefined
  behaviour (mismatched pack pragmas, wrong variadic types, wild pointers) is
  intentionally not compared.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed aggregates with floating members are rejected by value; pass them
  by pointer.
