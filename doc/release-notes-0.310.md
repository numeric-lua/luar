# Luar 0.310 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
extends the two-argument/two-upvalue J4 inliner to a shared single upvalue.

## Highlights

- **Shared upvalue.**  The inliner now accepts `x*k + y*k`, `x*k - y*k`
  and `x*k * (y*k)` when both GETUPVALs reference the same captured
  numeric upvalue.  The same result/argument scratch layout and restore
  rule as 0.309 apply: `x*k` in the result slot, `y*k` in the dead x slot,
  closure restored on a failed second load.
- **Coverage:** `jit/226` covers the three operators, single-upvalue
  mutation, integer/float tag change and GC.
- The other affine/upvalue paths, macOS JIT/ABI skips, numeric
  `version_num` release-check and release-workflow ownership remain in
  place.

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

Local results: **249 core/JIT test files**, **528 FFI test files**, the
official Lua 5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef
fuzzer, ASan/UBSan clean, shared-library checks and the benchmark gate
14/14.

## Known limitations

- Only the exact `x*k OP y*k` shape with one shared upvalue, two
  parameters and no branches/nested calls is accepted; other forms remain
  on the fallback.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
