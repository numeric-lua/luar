# ADR 0005 — jit.attach event scope

Status: accepted for the 0.261 line; trace events are future work.

## Context

LuaJIT exposes `jit.attach(callback, events)` with the `"trace"` events
(`"start"`, `"stop"`, `"abort"`), the `"record"` event and `"flush"`.
Luar implements the `"flush"` callback and rejects `"trace"`/`"record"` with
an explicit "not supported yet" error.

The obstacle is the call site.  Luar's only trace lifecycle hook,
`luari_jit_hotloop`, runs inside the interpreter while `LuaR_JIT` holds
pointers into the current trace (`J->trace[J->traces - 1]`, bytecode copies,
compiled code) and while `J->active_depth` may be non-zero.  A user callback
is arbitrary Lua: it can call `jit.flush()` (which would unmap code and zero
`J->traces`), `jit.off()`, or run loops that try to record another trace and
re-enter the same hook.  Calling it there would let the recorder's own state
be freed or replaced under its feet.

## Decision

Keep `jit.attach` flush-only and fail fast for `"trace"`/`"record"`.

* A truthful partial API is better than a silently lossy one: programs that
  need trace events see a clear error instead of callbacks that never fire.
* `jit.attach()` and `jit.attach(nil)` clear the callback; re-entry is
  guarded by `attach_busy`; callback errors are ignored, as in LuaJIT.
* The compatibility table marks `jit.attach()` as partial.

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

A safe implementation needs a bounded per-state event ring and a drain point
where no trace is executing (the interpreter safepoint used by J4, or the
entry of the next hotloop call).  Events would be queued with
`(what, trace_number)` and delivered in order; the callback signature
`(what, tr, func, pc, otr, oex)` would pass `nil` for the function/PC fields
when they are not available, documented explicitly.  Until that design is
implemented and tested, the error stays.
