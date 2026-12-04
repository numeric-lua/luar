# Luar 0.275 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
brings signed enum arrays back onto the J2/J4 cdata intrinsics.

## Highlights

- **Signed enum arrays trace again.**  The cdata array intrinsics now
  sign-extend according to the enum's C signedness instead of forcing the
  unsigned 32-bit view; signed enums no longer fall back to the interpreter.
  Stores through the same path convert with the enum's flag, so filling a
  signed enum array with -1, 0xffffffff, 7 or -8 stores the correct wrapped
  value.
- `ffi/407_enum_signedness` now checks a hot signed-enum sum (intrinsic hit
  counter and value), and the fill path for the edge values, comparing the
  JIT result with the interpreter for each.
- `doc/ffi.md` documents the intrinsic sign/zero extension rule.
- No user-visible semantics change: this is the performance path for the
  signed enum behaviour introduced in 0.273.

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
a clean ASan/UBSan pass.  The tarball reports `Luar 0.275.0`.

## Known limitations

- Enum arrays outside the bounded cdata intrinsic shapes (unbounded pointers)
  still read through the interpreter, as all cdata arrays do.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `ffi.C.NAME` is not traced by the JIT; hoist symbols in hot loops.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed aggregates with floating members are rejected by value; pass them
  by pointer.
