# Luar 0.327 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
enables float table reads combined with float K constants in J4.

## Highlights

- **Record-time `TGETF`.**  When the known table element is float, the
  recorder emits `TGETF` instead of `TGET`, using the known table when
  the stack slot is stale.
- **`TGETF` as a float producer.**  `ir_floatify` now accepts an incoming
  `TGETF` instead of rejecting it; the float-K path uses the IR producer
  type rather than `base[b]`.
- **Coverage:** `tests/jit/252_table_float_k.lua` covers `t[i]+2.5`,
  `t[i]-2.5` and `t[i]*2.5`, requiring native execution for all three.
- All previous CALL/upvalue/table/side-trace work, macOS JIT/ABI skips
  and release gates remain.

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

Local results: **274 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks, the 14/14 benchmark gate
and the 11-family J4 CALL gate.

## Known limitations

- The float-K table path requires a known table shape at record time;
  completely dynamic tables may still fall back.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
