# J4 tracing-IR foundation

This document describes the first layer of Luar's tracing subsystem.  It is
deliberately separate from the existing J2/J3 one-pass loop emitter so that
the working JIT can keep shipping while a trace compiler is built.

## Milestone status

The J4 core is implemented: the IR model/verifier, interpreter and guard-exit
recording, exit snapshots/restore, integer/table/K-op/call codegen, interior
side linking with depth/cycle accounting, interpreter safepoints, and live
array-to-hash side traces are all present and tested.  Remaining items are
extensions (native call exits, native-ABI stub spilling, float table
specializations, generalized chained side traces), not prerequisites for the
mid-loop side-trace milestone.

## Status

- Trace IR value/guard/exit model: **implemented** (`src/luar_trace.h`).
- Explicit verifier for ops, slots and exits: **implemented**.
- Exit-state snapshot/restore for live stack slots: **implemented**.
- Interpreter-side recorder for simple numeric loops: **implemented**
  (`luar_trace_record_loop`), with counters in `jit.stats()`
  (`ir_traces`, `ir_ops`, `ir_aborts`), including table/K-op loops.
- Interior guard-exit recording: **implemented** for the first exit of a
  Proto, counted by `jit.stats().ir_side_traces/ir_side_ops/ir_side_aborts`.
- Side-link metadata: depth cap 4, cycle detection against the root loop
  target, reported by `ir_max_depth`/`ir_cycles`.
- IR type/liveness analysis: **implemented** for integer and table ops.
- Float specialization consistency: after `ir_floatify`, a trace that still
  contains an integer arithmetic op on a float slot is rejected instead of
  emitted.  This prevents an independent `t = t * 1` or `u = s * -1` chain
  from reinterpreting a double payload as an integer; such loops fall back
  to the interpreter (or a supported J2 path).
- Mixed-width reductions: one trace may carry an integer accumulator (over
  an integer table or cdata array) beside a double accumulator (over a
  float table or cdata array).  Integer reads that do not feed the float
  chain are kept as integer ops, and the entry analysis checks a dynamic
  `GETTABLE` for a float payload before allowing integer-only emission.
- IR-to-x86-64 emission: **implemented for integer and table root traces**
  (constants, moves, guards, arithmetic, K-ops, `TGET`/`TSET`, `FORLOOP`,
  exit/ret), counted by `jit.stats().ir_compiled/ir_code_bytes`.
- Float-controlled `FORLOOP`: **implemented**.  After `FORPREP` the control
  triplet is uniformly integer or uniformly float; the recorder accepts both
  and marks the float form.  The emitter reproduces `floatforloop()`
  exactly (`step > 0 ? idx <= limit : limit <= idx`) with SSE comparisons,
  treating unordered/NaN results as loop termination, and shares the
  256-iteration safepoint budget with the integer form.  The entry check
  requires the live triplet to still match the recorded flavour, so an
  integer and a float recording of the same pc/base never share code.
  Float arithmetic without a table/cdata producer (`s = s + i` over a plain
  accumulator) is emitted as a mixed trace, and interior side traces keep
  the float control form.
- Side-trace linker: **implemented for live guard exits**.  Array→hash
  changes link from both native exits and IR-root exits; the IR side path
  executes an interior segment with generic hash lookup, snapshot/restore
  and `FORLOOP` continuation.  Counted by
  `ir_side_traces/ir_side_compiled/ir_side_executed`; `ir_side_start` and
  `ir_side_parent`/`ir_root_start` expose the interior start PC and its root; `ir_side_depth` reports the
  linked side depth and `LUAR_IR_MAX_DEPTH` is enforced at link time.
- Leaf calls: **one integer argument and one integer result inlined** for
  upvalue-free leaf bodies (`MULK`/`ADDK`/`SUBK`/`ADDI`), guarded by closure
  identity (`CGUARD`).  One-parameter closures whose leaf body combines the
  parameter with **one captured numeric upvalue** (`GETUPVAL` first, then
  one or two chained `ADD`/`SUB`/`MUL`/`ADDI`/`ADDK`/`SUBK`/`MULK` ops
  accumulating in the upvalue temp, then `RETURN1`) are also inlined: the
  upvalue is loaded per iteration through `LUAR_IR_ULOADI` (integer) or
  `LUAR_IR_ULOADF` (float) into the function slot (dead after the CGUARD),
  which writes nothing and exits at the CALL pc when the value's number
  flavour changed.  The fallible load is emitted before any stack write,
  keeping every later exit interpreter-consistent.  Float upvalues use the
  `FADD`/`FSUB`/`FMUL` helpers (and `FADDI`/`FMULK` for constants), which
  apply Lua's mixed numeric conversion to the guarded integer argument.  `GETUPVAL` of a Lua closure no longer poisons the integer-only
  check with a `TAG_OTHER` guard: the slot is left unguarded for the call's
  CGUARD, and the closure is remembered in `known_fn` (the destination slot
  holds the previous call's result at the backedge, not the closure).
  Unsupported calls fall back.
- Multi-argument leaves: two-argument bodies (`x*k+y`, `x+y*k`,
  `x*k+y*c`, the chain products `x*k*y` and `x*k*y*k`, and the shared
  `x*k OP y*k`) and the full three-argument
  integer matrix (`x OP y OP z`, all nine `+`/`-`/`*` combinations,
  including precedence-first `x+y*z`) are inlined.  Three-argument
  one-upvalue forms cover all 18 shapes (`x*k OP y OP z`,
  `x OP y OP z*k`, product-first `x*k OP y*z`, and the three-operation
  `x OP y*z*k` / `x*y*z*k`), and the two-upvalue `x*k+y*c+z` is
  supported.  The upvalue load uses the dead argument slot and restores
  the closure into the result slot on a flavour change; `jit/226`,
  `jit/230`-`jit/237` and the matrix fuzz cover them.
- `__index`: table helpers reject tables with a metatable, so the native
  and side paths fall back instead of bypassing metamethods.
- Differential coverage: deterministic array/hash rounds compare IR/side
  results against interpreter-computed expectations.
- Mixed bodies with table reads and inlined leaf calls: **recorded and
  linked**, including interior side exits.
- Multi-table bodies: **recorded and linked**; a hash-shape change in the
  second lookup produces an interior side exit.
- Safepoints: root traces yield to the interpreter every 256 FORLOOP
  iterations (`ir_yields`), so hooks/GC are not starved by a native loop.
- Depth/cycle handling: **implemented and tracked** (`ir_max_depth`,
  `ir_cycles`); depth 1 side segments execute, root-cycle exits are recorded.
- Machine-code emission from the IR: **implemented for integer root and
  interior segments**.
- Table-read IR codegen and helper: **implemented and covered by
  `jit.trace_ir().tget_selftest()`**, and table-read traces execute live
  under `ir=1`.  Table writes (`TSET`) are also emitted and execute live,
  including growth/rehash of an empty or too-small array.  The helpers
  call `luaH_setint`/`luaH_set` behind the same `__newindex` guard and
  return the current stack base; tests 42 and 231 cover preallocated and
  growing tables for integer/float/string/bool values.
- Live root-trace execution: **implemented behind `jit.opt.start("ir=1")`**;
  legacy JIT compilation is disabled for that loop while IR execution is
  enabled.  `ir_executed` counts successful entries, and unsupported
  traces (float/table ops) fall back to the existing JIT/interpreter;
  `jit.flush()` resets the counter.
- Generic-for roots: **implemented for the bulk FFI iterators**
  (`ffi.array_values`/`array_iter`/`array_numbers`).  `OP_TFORLOOP` is a
  trace root and a `TFORNEXT` IR op replays the VM's bulk fast path for the
  next element.  Scalar integer and float elements only; 8-byte, boolean
  and aggregate elements fall back to the interpreter.
- Generic-for roots over C-function iterators: **implemented**
  (`TFORCSTEP`).  When the TFORCALL target is a C closure or light C
  function that is not a bulk iterator (for example `string.gmatch`'s
  closure or `next`/`ipairsaux`), a helper performs the exact TFORCALL
  (slot copies, `luaD_call`, result slots, `savedpc` for error lines) plus
  the TFORLOOP control test at the end of each native iteration.  The loop
  stays native across the call; the helper re-reads and re-validates the
  iterator slot on every step and declines (exit at the TFORCALL pc) when
  it no longer holds a C function or when hooks are active.  Lua-closure
  iterators are still out of scope.

`jit.trace_ir().selftest()` exercises IR construction, verification, exit
snapshotting and restore.  `jit.trace_ir().exec_selftest()` compiles and
executes a small integer trace on hosts with native code generation.

## IR model

`LuaR_TraceIR` owns up to 64 instructions and 4 exits.  Instructions carry a
kind, three slot operands, the originating Proto PC and an integer/double
constant.  Supported ops currently cover:

- constants (`KINT`, `KFLOAT`),
- stack moves (`SLOAD`, `SSTORE`),
- tagged guards (`GUARD` with `LUAR_IR_TAG_*`),
- integer/float arithmetic (`ADD`, `SUB`, `MUL`, `DIV`),
- `FORLOOP`,
- exits and return.

The verifier rejects unknown kinds, out-of-range slots, guards with invalid
tags, malformed `FORLOOP` triples, bad exit indices and invalid exit states.

## Exit state

`LuaR_IRExitState` stores the resume PC, live slot count (up to 64), exact
Lua tag bytes and the 8-byte payload for each slot.  Snapshots are short-lived: they must
not cross a GC safepoint because collectable payloads are not rooted.
Restoring writes stack slots only, so no GC barrier is required.

The J2/J3 emitter reports an exact interior PC in
`jit.stats().last_exit_pc`; the tracing recorder uses the same resume PC and
this snapshot format for side exits.  Live side tests assert that
`ir_side_start > ir_side_parent` for prefixed table bodies, even when
another Proto has since compiled its own root.

## Trace-entry state contract

A root trace entry receives the live stack after the interpreter's FORLOOP
has prepared the next body execution.  The trace starts at the loop body,
does not reinitialize count/step/index, and its first action is the recorded
guard set.  `luar_trace_ir_guards_match()` checks those guards against the
live slots; failing guards must fall back to the interpreter before any
mutation.  An interior side segment starts at its recorded resume PC with
the accumulator/control state already advanced by the parent trace.

A first live-entry experiment produced an incorrect loop result because a
DynASM `if/else` scoped the arithmetic store/tag actions incorrectly.  With
braced action blocks, the loop emitter and live root path now produce the
correct result.  The guard contract remains the entry check; interior
side-segment linking is implemented for table guard exits, including
prefixed IR bodies recorded through the `MMBINI` bounds fix.

## Generic-for roots over bulk iterators

`OP_TFORLOOP` is a J4 root when the loop's `TFORCALL` targets one of the
VM's bulk array iterators (`ffi.array_values`, `ffi.array_iter`,
`ffi.array_numbers`).  The recorded range is the loop body, from the
`TFORLOOP` target through the `TFORCALL` immediately before the backedge.
At entry the interpreter has already produced the current element, so the
trace consumes it, and a `TFORNEXT` op at the body's end runs the same bulk
fast path as the interpreter (`luar_try_bulk_tforcall`) to produce the next
one and advance the iterator.

The iterator closure is deliberately **not** guarded: a generic-for
expression such as `ffi.array_values(a)` builds a fresh closure per call,
and a `CGUARD` on it would make the trace valid for one call only.  The
helper re-validates the live closure and state on every native step instead;
a closure that is no longer a bulk iterator exits at `TFORCALL` and the
interpreter performs the regular call.  Element tags are guarded by the
body's own guards, so a different element shape exits before any mutation.

When the helper reports exhaustion it writes nil into the control slot and
the trace finishes the loop in place; the VM resumes at the instruction
after `TFORLOOP` (`CLOSE`), exactly as the interpreter would.  An exit at
the root start drops the trace: there is no alternative TFOR shape to link,
and re-entering the same entry guards on every iteration would only add
overhead.  The 256-iteration safepoint budget is shared with `FORLOOP` roots.

Only scalar elements whose result tag is stable for the whole loop are
traced: `int8/16/32`, `uint8/16/32`, enum, `float` and `double` kinds.
8-byte integers are rejected because `array_numbers` may switch between a
Lua integer and a float above `math.maxinteger`; booleans are rejected
because they have no arithmetic tag.  Both stay on the interpreter's bulk
path.

## Generic-for roots over function-valued iterators

When the TFORCALL target is any other function value (a C closure, a light
C function or a Lua closure), the root is recorded with a `TFORCSTEP` op
instead.  For a Lua-closure iterator the helper runs the callee through the
same `luaD_call` the interpreter would use, so yield, error and
stack-growth semantics are identical by construction, and the callee's own
loops keep their JIT hooks; the win is only the native body and loop
control around the call.
The op's helper (`luar_trace_tfor_cstep`) mirrors the interpreter's
`TFORCALL`+`TFORLOOP` pair exactly: it copies function/state/control, sets
`savedpc` one instruction past the TFORCALL (so error lines match the
interpreter's `ProtectNT` behaviour), performs `luaD_call`, and reports
whether the control slot is non-nil.  Because `luaD_call` can move the
stack, the helper returns the current base through an out-parameter and the
emitted code reloads its base register after every step.

The iterator slot is **not** guarded at entry: the helper re-reads and
re-validates it on every step, so a trace stays valid across fresh iterator
closures of the same loop and a slot that no longer holds a C function
exits at the TFORCALL pc (before any call happened) for the interpreter to
run the generic path.  Result slots are validated by the body's own guards
on every iteration; an element whose tag changed mid-loop exits at the
reading instruction, as in any other trace.  The loop terminates natively
when the control slot becomes nil, resuming the interpreter at the
instruction after TFORLOOP (e.g. the `CLOSE` of the loop's TBC slot).  The
256-iteration safepoint budget is shared with the other roots; hooks make
the helper decline because `luari_jit_try_run` already refuses entry with
`hookmask != 0`.

## Next milestones

1. Inline Lua-to-Lua iterator bodies, so generic-for roots are not limited
   to the bulk FFI iterators and plain C-function iterators (`TFORCSTEP`).
2. Extend interior recording to call exits and multi-table bodies.
3. Add exit-stub state spilling to the native ABI (snapshot/restore is in
   place for the IR path).
4. Generalize the side linker beyond array→hash shape changes and enforce
   explicit depth caps for chained side traces.
5. Add differential tests against the interpreter and existing J2/J3 paths
   for all side-exit fixtures.

## Exit state is stored in the stack, not in registers

Every J4 instruction writes its result payload and tag directly to the
interpreter's stack slot before the next instruction.  No value lives only in
a machine register across instructions, so a guard or helper failure already
leaves the frame in an interpreter-consistent state.  Root and side failures
therefore return the exact failing PC, and side-chain fallback resumes at the
deepest node start rather than restoring a C-side copy.

`LuaR_IRExitState` remains useful as trace metadata and for selftests, but it
is not a native register-spill buffer.  A generated spill stub would duplicate
state that is already in the Lua stack; the J4 design deliberately avoids
that second copy.
