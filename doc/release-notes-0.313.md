# Luar 0.313 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
adds the three-argument/two-upvalue affine leaf `x*k + y*c + z` to J4.

## Highlights

- **`x*k + y*c + z`.**  J4 accepts this three-argument leaf with two
  captured numeric upvalues, including mixed int/float pairs.  `x*k` runs
  in the result slot, `y*c` in the dead x slot, then z is added.  A failed
  c load restores the closure into the result slot; x/y/z remain intact
  for the interpreter's CALL.
- **Recorder fix:** the second addition's `MMBIN` marker is skipped
  explicitly; the prototype previously fell into a per-call CALLEXIT
  (`ir_call_exits`) instead of inlining.
- **Measured:** 1.5M calls run in **12.4 ms vs 51.9 ms** interpreted
  (~4.2x) on the development host.
- **Coverage:** `jit/233` checks execution, k mutation, c tag change and
  GC; new benchmark row `j4/call_threearg_2uv`.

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

Local results: **255 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- Only the exact `x*k + y*c + z` shape is accepted; other three-argument
  two-upvalue forms, branches and nested calls remain on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
