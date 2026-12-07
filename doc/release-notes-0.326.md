# Luar 0.326 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This is a J4
correctness release for float-K updates.

## Fix

- **No in-place ITOF.**  The float-K recorder converts an integer source
  with `ITOF` into the result slot.  If the source and result were the
  same visible local (`x = x + 0.5`), that conversion would change the
  slot's visible type or loop-control state.  The recorder now refuses
  the in-place integer case and leaves the loop interpreted, which
  performs the update exactly.
- Coverage: `tests/jit/251_inplace_float_k.lua` runs the in-place update,
  compares value/type with the interpreter, and requires the local to
  become float.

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

Local results: **273 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks, the 14/14 benchmark gate
and the J4 CALL gate.

## Known limitations

- `DIVK`/`MODK`/`IDIVK` with float constants still fall back.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
