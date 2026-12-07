# Luar 0.319 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
completes the shared integer three-argument fold.

## Highlights

- **Four `x*k ± y*k ± z` forms.**  Each folds to `(x ± y)*k ± z` with one
  ULOAD and one multiply.  Integer wrap semantics are preserved, including
  overflow at `math.maxinteger`/`math.mininteger`.
- **Float subtraction fallback.**  Shared float k with subtraction keeps
  the interpreter path so floating-point rounding is unchanged.
- **Coverage:** `tests/jit/239_shared_three_arg.lua` covers all four
  forms, overflow, mutation, tag change, the float fallback and GC.
- All previous affine/upvalue and three-argument paths, macOS JIT/ABI
  skips, numeric `version_num` release-check and release-workflow
  ownership remain.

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
tools/upstream-check.sh
make release-check
make test-dist
```

Local results: **261 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- Shared float add remains on the folded/two-load path; subtraction uses
  the interpreter to preserve rounding.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
