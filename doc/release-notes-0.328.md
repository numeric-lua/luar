# Luar 0.328 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
speeds up float array reads in the J4 table helper.

## Highlights

- **TGETF array fast path.**  For `1 <= key <= asize`, the helper checks
  the stored array tag and reads the double directly; only keys outside
  the array part use the hash lookup.  Metatable-bearing tables still
  reject the native path.
- **Measured:** `t[i]+2.5` improves from ~1.0x to **1.31x** on the
  `j4/table_float_k` benchmark; the J4 gate requires 1.2x.
- The TGETF/float-K trace path, all CALL/upvalue forms and the table
  roots/side traces remain; macOS JIT/ABI skips and release gates remain.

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

Local results: **275 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks, the 14/14 benchmark gate
and the 13-family J4 gate.

## Known limitations

- The fast path covers array-part keys only; sparse/hash keys still use
  the lookup, and metatable tables stay on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
