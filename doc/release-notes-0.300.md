# Luar 0.300 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  **0.300 is the
surface-verification milestone**: the Lua 5.5.1 base, the FFI surface and
the J1–J4 JIT tiers are released together with a full verification pass.
This release is docs/tests only; no runtime semantics changed.

The complete state of the runtime at this tag — what is implemented, the
verification matrix and every known limitation — is recorded in
[`doc/milestone-0.300.md`](https://github.com/numeric-lua/luar/blob/v0.300.0/doc/milestone-0.300.md).

## Highlights

- **Milestone record:** `doc/milestone-0.300.md` documents the Lua 5.5.1
  base, the opt-in FFI surface, the J1 recorder, J2/J3 loop tiers, the
  opt-in J4 tracing IR and the `jit.util` subset, followed by the full
  verification matrix and the limitations that remain.  README status and
  roadmap text now point at the 0.300 milestone.
- **`tests/compat/milestone_300.lua`** is a torch-free milestone check: the
  `0.300.0` version identity (`luar.version`, `luar.version_num`,
  `luar.lua_version`), `require("jit")` and `require("jit.util")` surfaces,
  `require("table.new")`/`require("table.clear")`, `table.new`/`table.clear`
  behaviour, and an FFI availability guard that verifies
  `luar.features.ffi` agrees with `require("ffi")`.  The same file passes
  with and without `WITH_FFI=1`.
- The two preceding tests-only releases are part of this milestone:
  `tests/ffi/478_ffi_c_symbols.lua`/`c_symbols` (ffi.C/ffi.load symbol
  identity, missing symbols and recovery) and `tests/ffi/479_ffi_copy.lua`/
  `copy_matrix` (ffi.copy between arrays, strings and cdata, zero lengths
  and error paths, with only disjoint copies).
- No runtime, bytecode, C API or FFI changes.

## Verification

Full matrix at the tag, on Linux x86-64:

- **241** core/JIT test files and **483** FFI test files, 0 failures.
- LuaJIT differential guard **54/54 identical** on both reference builds
  (the local development LuaJIT and the Ubuntu 2.1 release).
- Stock-Lua differential guard 10/10.
- 5000-case deterministic cdef fuzzer, clean.
- `tests/asan.sh` (ASan+UBSan, all suites plus the fuzzer) clean.
- Shared library and C ABI: `make WITH_FFI=1 shared test-shared` all checks
  pass (167 exported symbols).
- Official Lua suite: per-file 31/31 and the canonical harness PASS.
- luatorch suite: **1114 passed, 0 failed**; the Luar consumer path
  `tests/consumer/luatorch.lua` also passes against the real
  `libluatorch.so` (0.37.0).
- `release-check` and `test-dist` clean; the tarball reports
  `Luar 0.300.0`.

## Known limitations

- The JIT is partial and x86-64-only: J2 compiles a whitelisted set of
  numeric/table loop shapes, J4 is opt-in, and general traces, side-exit
  chains, GC barriers in compiled code, arbitrary calls and 64-bit cdata
  struct-field access stay interpreted or fall back to J2.
- The per-backedge JIT check costs call-heavy interpreted workloads
  1.1–1.3x versus stock Lua; `doc/performance.md` records both wins and
  losses.
- FFI parser/ABI scope: `long double`, `_Complex`, vectors, `_Atomic`,
  `__int128`, other attributes, non-x86-64 hosted packed thunks and full
  macOS ABI verification remain open.  Overlapping `ffi.copy` is
  unspecified, owned-array bounds checks are stricter than LuaJIT's, and
  `ffi.string` accepts only char pointers/arrays.
- The luatorch *test suite* targets LuaJIT's 5.1 globals; run on Luar with
  `unpack`/`loadstring` shims it reaches 1111/1114, missing LuaJIT-only
  `math.tanh` and non-char `ffi.string`.  The supported consumer path is
  `tests/consumer/luatorch.lua`, which passes.
- Linux x86-64 is the fully verified target; the macOS CI job is optional
  and arm64 has no JIT tier.  Lua 5.6 is not released yet.

See [`doc/milestone-0.300.md`](https://github.com/numeric-lua/luar/blob/v0.300.0/doc/milestone-0.300.md) for the details behind
each limitation.
