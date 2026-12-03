# ADR 0005 — jit.attach event scope

Status: accepted for the 0.261 line.  The `flush` event and the trace
`start`/`stop`/`abort` events are implemented; `record` remains future work.

## Context

LuaJIT exposes `jit.attach(callback, events)` with the `"trace"` events
(`"start"`, `"stop"`, `"abort"`), the `"record"` event and `"flush"`.
Luar implements the `"flush"` callback and deferred trace `"start"` events.
`"record"` is rejected with an explicit error; trace `"stop"` events are
delivered when `jit.flush` releases traces, and `"abort"` is delivered when a
trace snapshot cannot be recorded into IR.

The obstacle is the call site.  Luar's only trace lifecycle hook,
`luari_jit_hotloop`, runs inside the interpreter while `LuaR_JIT` holds
pointers into the current trace (`J->trace[J->traces - 1]`, bytecode copies,
compiled code) and while `J->active_depth` may be non-zero.  A user callback
is arbitrary Lua: it can call `jit.flush()` (which would unmap code and zero
`J->traces`), `jit.off()`, or run loops that try to record another trace and
re-enter the same hook.  Calling it there would let the recorder's own state
be freed or replaced under its feet.

## Decision

Deliver `flush` synchronously and queue trace `start` events in a bounded
per-state ring (16 entries, overflow counted and dropped).  The ring is
drained at safe points where no trace pointer is live: the next hotloop entry
and the `jit.status` / `jit.stats` / `jit.traces` / `jit.flush` API calls.

* The callback receives `("start", trace_number)` when a trace is recorded and
  `("stop", trace_number)` for each trace released by `jit.flush`; `func`/`pc`
  are not passed yet and the omission is documented.
* A callback may flush or disable the JIT while draining: the drain loop
  re-reads the attach state after every callback and the hotloop re-checks
  `enabled` before touching trace state.
* `jit.attach()` and `jit.attach(nil)` clear the callback and the pending
  queue; re-entry is guarded by `attach_busy`; callback errors are ignored,
  as in LuaJIT.
* `record` is rejected explicitly; `stop` is delivered on flush and `abort`
  when recording fails, and the compatibility table marks `jit.attach()` as
  partial.

## Rejected alternatives

1. **Synchronous callbacks from `luari_jit_hotloop`.**  A callback that calls
   `jit.flush()`/`jit.off()` invalidates live recorder pointers; a callback
   that loops re-enters the hook.  Both are correctness hazards, not just
   re-entrancy nuisances.
2. **Pretending to support `"trace"` and never firing it.**  Silent divergence
   from the documented API; makes profiling code look correct while producing
   nothing.
3. **Emitting trace events only at `jit.status()`/`jit.stats()`.**  Arbitrary
   delivery points make the callback timing unpredictable and still require a
   queue with the same lifetime problems.

## Future work

`abort` events are delivered for the two IR-recording failure paths (rejected
recording and a disabled allocator with a TNEW in the trace); the remaining
recorder aborts and the function/PC arguments are still future work.  `record` needs the
recorder to expose its in-progress trace.  The queue and drain points are in
place; extending the event set is a matter of adding those sites and the
`func`/`pc` arguments.
