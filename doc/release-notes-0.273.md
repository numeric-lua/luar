# Luar 0.273 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release fixes
enum signedness to match C and LuaJIT.

## Highlights

- **Enums now choose their underlying signedness like C does.**  An enum with
  a negative enumerator is signed; an enum whose enumerators are all
  non-negative is unsigned (the C23/GCC rule LuaJIT follows).  Previously
  every enum went through the unsigned 32-bit path: a signed enum holding -1
  printed as -1 but `tonumber`, casts and arithmetic saw 4294967295 — three
  different answers for the same value.
- The rule is applied in the parser and used by conversions, `tonumber`,
  casts, arithmetic, struct fields and array elements; J4 cdata loads trace
  only unsigned enums and fall back to the interpreter for signed ones.
- New `enum_sign` differential case compares negative, high-bit and cast
  shapes with LuaJIT (**31/31**), and `ffi/407_enum_signedness` covers a
  signed enum returned from C, signed arrays and the J4 fallback.  The
  existing J2/J4 enum tests use an unsigned enum (the case the intrinsic
  supports).
- `doc/ffi.md` describes the real rule.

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
LuaJIT guard 31/31, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.273.0`.

## Known limitations

- A signed enum array read stays on the interpreter in J4 (correct but not
  traced); unsigned enums keep the cdata intrinsic.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed aggregates with floating members are rejected by value; pass them
  by pointer.
