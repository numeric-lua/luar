# Luar 0.325 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
fixes float K constants in J4.

## Fix

- **Float `ADDK`/`SUBK`/`MULK`.**  These bytecodes previously aborted the
  trace when the constant was float (the recorder zeroed the integer
  payload).  Now an integer source is converted with `ITOF` and combined
  through `FADDI`/`FMULK`; a float source uses the float op directly.
  `SUBK` uses the negated constant.  `FMULK` is also accepted by the
  float-consistency pass.
- **Natural expressions now trace.**  `f(i + 0.5, 2.5)`, previously
  falling back because of `ADDK`, now compiles and executes natively.
- Coverage: `tests/jit/250_float_k.lua` covers add/sub/mul with integer
  and float sources and requires native execution for all four.

## Verification

```sh
make test
make WITH_FFI=1 test
make JIT=0 WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-shared
tests/upstream/run.sh --jobs 4
make WITH_FFI=1 test-asan
make bench-gate
make j4-gate
tools/upstream-check.sh
make release-check
make test-dist
```

Local results: **272 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks, the 14/14 benchmark gate
and the J4 CALL gate.

## Known limitations

- `DIVK`/`MODK`/`IDIVK` with float constants still fall back; only
  add/sub/mul were generalized.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
