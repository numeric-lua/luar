# Luar 0.323 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This is a J4
correctness release.

## Fix

- **All three argument slots are guarded.**  The three-argument leaf
  inliner guarded `a+1` and, only for two-argument calls, `a+2`; `a+3`
  was unguarded.  If the third argument changed from integer to float,
  the installed trace could keep reading its float payload as an integer.
  The CALL path now emits an integer guard for every argument slot; a
  mismatch exits to the interpreter, which produces the exact result.
- Coverage: `tests/jit/246_three_arg_tag_guard.lua` changes the second
  and third arguments between integer and float, checks the mixed result
  type, and restores the integer case.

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

Local results: **268 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks, the 14/14 benchmark gate
and the 10-family J4 CALL gate.

## Known limitations

- The guards are integer-only for the current inliner; float-argument
  leaves remain on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
