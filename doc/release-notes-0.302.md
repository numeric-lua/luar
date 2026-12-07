# Luar 0.302 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
completes the J4 generic-for/call line started in 0.301 and adds native
float-controlled numeric for loops.

## Highlights

- **Native float `FORLOOP` in J4.**  A float-controlled numeric `for` loop
  is now a native trace root instead of falling back to J2/the interpreter.
  The recorder accepts a uniform float control triplet and marks the
  `FORLOOP` op; the emitter reproduces Lua's exact `floatforloop()`
  condition (`step > 0 ? idx <= limit : limit <= idx`) in SSE, including
  unordered/NaN comparisons and `idx + step` overflow to infinity.  It
  shares the 256-iteration safepoint budget with the integer form; the entry
  check requires the live triplet to keep the recorded flavour; interior
  side traces inherit it.  `j4/float_for` measures **14.4 ms vs 19.7 ms**
  interpreted (1M-equivalent workload, ~1.37x), within ~10% of J2.
- **Float upvalue call inlining.**  J4 can inline leaf closures reading a
  captured float upvalue (`ULOADF`/`FADD`/`FSUB`/`FMUL`), with mixed
  numeric conversion for the guarded integer argument:
  `j4/call_leaf_upvalf` **10.0 ms vs 34.2 ms** interpreted (~3.4x).
- **Two-op upvalue bodies.**  `x * k + 3`, `x * k - x` and similar
  one/two-op bodies over one captured integer upvalue are inlined, with
  the upvalue load re-read and validated every iteration.
- **Lua-closure iterators in TFORCSTEP.**  Generic-for roots now also
  accept Lua closures through the same `luaD_call` as the interpreter,
  preserving yield/error/stack semantics; `j4/tfor_luaiter` is ~1.14x
  over interpreted because the iterator call dominates.
- **Interpreter hook fast path.**  The continuation check is inline with a
  two-load early-out and the backedge gate is one `luar_hascode` byte:
  `numeric/fib` 1.12x -> 1.05x and `coroutine/ping_pong` 1.36x -> 1.19x
  versus stock Lua on the development host.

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
14/14.  The tarball reports `Luar 0.302.0`.

## Known limitations

- The J4 float form covers uniform float triplets; mixed/invalid control
  triples still fall back, and arbitrary Lua/C calls remain interpreted or
  use the narrow inliner.
- TFORCSTEP still performs one `luaD_call` per element; C-iterator gains
  are modest (~1.1-1.17x) because the call dominates.
- Upvalue inlining is limited to one captured integer/float upvalue and at
  most two arithmetic ops; no branches, nested calls or two upvalues.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
