# Luar 0.301 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  **0.301 is a
JIT coverage release**: the J4 tracing tier takes the first two steps of
the generic-for/call-inlining line in `doc/jit-design.md` §13 — generic-for
loops over C-function iterators become trace roots, and leaf calls to
closures with one captured integer upvalue are inlined.

## Highlights

- **C-iterator generic-for roots (`LUAR_IR_TFORCSTEP`).**  A generic-for
  loop whose `TFORCALL` targets a C closure (e.g. `string.gmatch`'s
  iterator) or a light C function (e.g. `next`, `ipairsaux`) that is not a
  bulk FFI iterator now runs as a J4 trace.  A helper performs the exact
  TFORCALL semantics — slot copies, `savedpc` for unchanged error lines,
  `luaD_call`, result slots — plus the TFORLOOP control test at the end of
  each native iteration, so the loop stays native across the call.  The
  helper re-validates the iterator slot on every step and exits at the
  TFORCALL pc (before any call) when hooks are active or the slot no longer
  holds a C function; Lua-closure iterators remain interpreted.
- **Leaf-call inlining with a captured upvalue (`LUAR_IR_ULOADI`).**
  One-parameter Lua closures whose body is a single arithmetic op between
  the argument and one captured integer upvalue
  (`function (x) return x * k end`) are inlined into the caller's trace.
  The upvalue is re-read on every iteration through the CGUARDed closure,
  so a same-tag mutation stays native; a tag change exits at the CALL pc
  with the stack intact for the interpreter's generic call.  A
  `for i=1,1.5M do s = s + f(i) end` microbenchmark runs ~4-5x faster than
  the interpreted default on the development host.
- **Recorder fix.**  Arithmetic ops now mark their destination slot as
  trace-written, so a later read of that slot no longer emits a guard
  against the slot's stale record-time tag.  That stale guard rejected
  otherwise-valid traces — for example a body temporary that overlaps the
  TFORCALL argument area, which holds the iterator closure copy (tag OTHER)
  at the backedge.
- **`GETUPVAL` of a Lua closure** no longer emits a `TAG_OTHER` guard that
  made the integer-only check reject every such loop: the slot is left for
  the call's CGUARD and the closure is remembered in `known_fn` (at the
  backedge the destination slot holds the previous call's result, not the
  closure).

## Verification

Full matrix at the tag, on Linux x86-64 (details in
`doc/performance.md` and the gate report):

- **243** core/JIT/compat/consumer test files pass with 0 failures on the
  default build and on `JIT=0`; with `WITH_FFI=1` the FFI suite brings the
  total to **527** files, 0 failures.
- Stock-Lua differential guard 10/10 identical; LuaJIT differential guard
  54/54 identical.
- 5000-case deterministic cdef fuzzer, clean.
- `tests/asan.sh` (ASan+UBSan, all suites plus the fuzzer) clean.
- Shared library and C ABI: `make WITH_FFI=1 shared test-shared` passes
  (stock Lua 5.5 C module through `libluar.so`, no interposition,
  pkg-config static and shared links).
- Official Lua suite: per-file 31/31 and the canonical harness PASS.
- `make bench-gate`: PASS (14 checked).
- `release-check` and `test-dist` clean; the tarball reports
  `Luar 0.301.0`.

## Known limitations

- The new paths are narrow by design: TFORCSTEP covers only C-function
  iterators (Lua iterators and metamethod-bearing loops stay interpreted),
  and the leaf inliner accepts a single integer upvalue and no branches.
  Float upvalues, `next_value`/`reader`-style iterator chains and
  Lua-to-Lua call tracing remain open (jit-design §13 steps 2–4).
- The JIT is partial and x86-64-only: J2 compiles a whitelisted set of
  numeric/table loop shapes, J4 is opt-in (`jit.opt.start("ir=1")`), and
  general traces, side-exit chains, GC barriers in compiled code and
  arbitrary calls stay interpreted or fall back to J2.
- The per-backedge JIT check costs call-heavy interpreted workloads
  1.1–1.3x versus stock Lua; `doc/performance.md` records both wins and
  losses.
- FFI parser/ABI scope is unchanged from 0.300: `long double`, `_Complex`,
  vectors, `_Atomic`, `__int128`, other attributes, non-x86-64 hosted
  packed thunks and full macOS ABI verification remain open.
- Linux x86-64 is the fully verified target; the macOS CI job is optional
  and arm64 has no JIT tier.  Lua 5.6 is not released yet.
