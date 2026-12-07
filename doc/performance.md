> **Hook-cost check (2026-12-06, development host).**  Two interpreter-hook
> fast paths cut the JIT-on overhead on call-heavy code.  The per-call
> continuation check (`luari_jit_continue`, a real C call on every Lua call
> entry and C-callee return) gained an inline early-out: no JIT state or no
> continuation installed for the Proto costs two loads and one branch.  The
> per-backedge run gate (five scattered Proto loads) collapsed to a single
> `luar_hascode` byte, set at every intrinsic/code/IR-root install and
> never cleared (a stale flag costs one fast-failing try_run call).  On the
> corpus: `numeric/fib` 1.12-1.19x -> **1.05x** versus stock Lua,
> `coroutine/ping_pong` 1.29-1.36x -> **1.19x**, `string/format` ~1.11x.
> The residual on ping_pong is mostly build layout (a WITH_JIT=0 build
> measures 1.14x), and on gmatch-style loops the per-TFORCALL FFI hook
> probes, not the JIT gate.  No semantics changed; the full suite, the
> differential guards and ASan stay green.
>
> **Lua-iterator TFORCSTEP check (2026-12-06, development host).**
> TFORCSTEP
> roots now also accept Lua-closure iterators: the helper runs the callee
> through the same `luaD_call` the interpreter uses, so yield, error and
> stack-growth semantics are unchanged by construction (covered: an error
> mid-iteration with byte-identical message, a stack-growing nested call,
> and a coroutine yield across the generic-for).  The win is only the
> native body plus loop control around the call: `j4/tfor_luaiter` (300k
> elements) measures 14.7 ms with `ir=1` versus 16.5 ms interpreted
> (~1.1x).  LuaJIT fully inlines the same loop (0.43 ms, ~48x), which is
> exactly the iterator-body-inlining milestone (jit-design §13 step 2).
>
> **Float upvalue inline check (2026-12-06, development host).**
> The
> J4 leaf inliner now accepts a captured float upvalue: `ULOADF` loads it
> per iteration (writing nothing when the flavour changed, so the CALL-pc
> exit state stays intact) and the body runs through the `FADD`/`FSUB`/
> `FMUL` helpers with Lua's mixed numeric conversion on the guarded integer
> argument.  The `j4/call_leaf_upvalf` row (`s = s + f(i)` over
> `function (x) return x * 0.5 end`, 1.5M iterations) measures 16.3 ms with
> `ir=1` versus 64.0 ms interpreted (~3.9x); a same-shaped int-upvalue loop
> is 11.5 ms (the float path pays the helper's conversion branches).
> LuaJIT's register-allocated trace (1.3 ms) remains the gap.
>
> **Upvalue leaf-inline check (2026-12-06, development host).**
> J4 now
> inlines one-parameter Lua closures whose leaf body combines the argument
> with one captured integer upvalue (`GETUPVAL`; `ADD`/`SUB`/`MUL`;
> `RETURN1`).  The upvalue is loaded per iteration through the new
> `LUAR_IR_ULOADI` op into the (post-CGUARD dead) function slot, so a
> same-tag mutation stays native and a tag change exits at the CALL pc
> with the slot intact.  A `for i=1,1.5M do s = s + f(i) end` loop over
> `function (x) return x * k end` went from 63.2 ms interpreted (the
> default tier pays the call-exit fallback) to **14.6 ms** with `ir=1`
> (~4.3x; stock Lua 47.6 ms, LuaJIT 1.32 ms — their register-allocated
> trace-through-call remains the gap to close).  Two record-side fixes
> were needed: `GETUPVAL` of a Lua closure no longer emits a
> `TAG_OTHER` guard that poisoned the integer-only check (the slot is left
> for the call's CGUARD, and the closure is remembered in `known_fn`
> because at the backedge the destination slot holds the previous call's
> result), and arithmetic ops mark their destination as trace-written so
> body temporaries no longer get stale-tag guards.  The latter also
> unblocked TFOR bodies whose temporaries overlap the TFORCALL argument
> area.  `tests/jit/56_ir_call_exit.lua` and `j4/call_exit` now use a
> two-upvalue callee to keep covering the non-inlined CALLEXIT path.
> Coverage: `tests/jit/226_inline_upval_ir.lua`.
>
> **TFORCSTEP check (2026-12-06, development host).**
> Generic-for loops
> over C-function iterators (`string.gmatch`'s closure, `next`,
> `ipairsaux`) are now J4 roots: a `TFORCSTEP` helper performs the exact
> TFORCALL+TFORLOOP step (`luaD_call` included) at the end of each native
> iteration, so the loop stays native across the call.  On the new
> `j4/tfor_gmatch`/`j4/tfor_ipairs` rows this is ~1.11x/~1.08x over the
> interpreter (best CPU ms, REPEAT=5); the C call itself dominates both
> sides.  A gmatch word-count microcheck went from 2.75 ms (Luar default,
> paying the per-backedge hook) to 2.49 ms with `ir=1`, parity with stock
> Lua's 2.51 ms; LuaJIT's interpreter still wins this workload (~1.6 ms),
> and its `recff_ipairs` specialisation (0.017 ms on the ipairs sum) shows
> the gap that inlining Lua/C iterator bodies (jit-design §13 step 2) must
> close.  The same change fixed the J4 recorder to mark arithmetic
> destinations as trace-written: a body temporary that overlaps the
> TFORCALL argument area (which holds the iterator closure copy at the
> backedge) no longer produces a stale OTHER-tag guard that rejected the
> whole trace.  Coverage: `tests/jit/225_tfor_cstep_ir.lua`.
>
> **0.261.0 unsigned-int64 TFOR check (2026-11-29, development host).**
> `array_numbers` over `uint64_t` is now a J4 TFOR root while values fit
> `lua_Integer`; the native step compares each element before writing and
> exits to the interpreter at the first value above `maxinteger`.  A 100k
> all-fitting sum traces natively; an array ending in `2^63` stays exact
> through the fallback (`jit/224`).
>
> **0.260.1 width-guard fix (2026-11-29).**  The J4 TFOR entry now also
> validates `ArrayIterState.width`; a trace recorded for `int32_t` cannot
> silently read an `int16_t` array with 4-byte loads.  No performance
> change; `jit/224` covers the int32 -> int16 reuse and the fuzzer drives
> the J4 root across the randomized numeric kinds.
>
> **0.260.0 J4 signed-int64 TFOR check (2026-11-29, development host).**
> `array_numbers` over signed `int64_t` is now a J4 TFOR root: the inline
> step loads the full 64-bit integer and writes a Lua integer.  On 1M
> elements a sum drops from 10.23 ms interpreted to 2.51 ms with `ir=1`
> (~4.1x).  Unsigned `uint64_t` above `math.maxinteger` is not traced and
> stays exact on the fallback path; `tests/jit/224_tfor_int64_ir.lua`
> covers limits, trace counters and unsigned fallback.
>
> **0.259.0 J4 TFORNEXT inline check (2026-11-29, development host).**
> The state pointer is extracted once per trace entry and cached; the
> per-element loop now reads/advances `ArrayIterState` natively instead of
> calling a C helper.  On 1M `array_values` sums (trace flushed and warm):
> float32 11.21 -> 3.37 ms (3.3x), double 13.72 -> 3.21 ms (4.3x), int32
> 14.27 -> 3.76 ms (3.8x).  Against 0.258's helper-per-element trace
> (~7.3-8.0 ms) this is another ~2.2-2.4x.  `array_values` with a second
> (nil) result, index-only `array_iter`, exhaustion, repeat calls and
> non-bulk iterators are covered by `tests/jit/223_tfor_bulk_ir.lua`.
>
> **0.314.0 full three-argument matrix (2026-12-07, dev host).**
> All nine `x OP y OP z` integer combinations now execute as J4 traces,
> including the product-first `x+y*z`/`x-y*z` bytecode shape.  `jit/230`
> runs all nine and checks `ir_executed`; no new benchmark is needed (the
> forms have the same call/return cost as `j4/call_threearg`).
>
> **0.313.0 three-arg/two-upvalue check (2026-12-07, dev host).**
> J4 inlines `x*k + y*c + z` with three arguments and two captured
> numeric upvalues.  `x*k` runs in the result slot, `y*c` in the dead x
> slot, then z is added; a failed c load restores the closure.  On 1.5M
> calls the form is **12.4 ms vs 51.9 ms** interpreted (~4.2x); `jit/233`
> covers mutation, tag change and GC.
>
> **0.312.0 three-argument upvalue check (2026-12-07, dev host).**
> J4 inlines `x*k+y+z`, `x+y*k+z` and `x+y+z*k` with one captured
> integer/float upvalue.  The first two use the result slot for k; the
> third computes x+y first and uses the dead x slot for k with closure
> restoration.  On 1.5M calls the first form is **9.2 ms vs 43.9 ms**
> interpreted (~4.8x); `jit/232` covers mutation, tag change and GC.
>
> **0.325.0 float K constants (2026-12-07, dev host).**
> `ADDK`/`SUBK`/`MULK` with float constants now emit `ITOF` +
> `FADDI`/`FMULK` (or the float op directly when the source is float)
> instead of aborting; `FMULK` is accepted by float consistency.  The
> natural call `f(i+0.5, 2.5)` now executes natively; `jit/250` covers
> add/sub/mul with int and float sources.
>
> **0.329.0 TGET array fast path (2026-12-07, dev host).**
> The generic integer table helper checks the array tag and reads the
> integer directly for keys in the array part.  `j4/table_int` measures
> **2.05x** (0.69 ms vs 1.40 ms for 200k reads).
>
> **0.328.0 TGETF array fast path (2026-12-07, dev host).**
> The generic float table helper checks the array tag and reads the
> double directly for keys in the array part, avoiding the hash lookup.
> `j4/table_float_k` moves from ~1.0x to **1.31x**; the J4 gate now
> requires 1.2x.
>
> **0.327.0 float table/K (2026-12-07, dev host).**
> Record-time `TGETF` plus IR-producer typing lets `t[i]+2.5`,
> `t[i]-2.5` and `t[i]*2.5` execute natively; `ir_floatify` now accepts
> `TGETF` as an already-float producer.  `jit/252` covers all three.
>
> **0.326.0 float-K/in-place audit (2026-12-07, dev host).**
> Float `ADDK`/`SUBK`/`MULK` on direct int sources use `ITOF` +
> `FADDI`/`FMULK`; in-place `x = x + 0.5` on an integer local is refused
> so the interpreter preserves the visible type.  `jit/250`/`jit/251`
> cover the supported and refused cases; `t[i]+2.5` stays on the fallback.
>
> **0.325.0 float K constants (2026-12-07, dev host).**
> `ADDK`/`SUBK`/`MULK` with float constants emit `FADDI`/`FMULK` rather
> than aborting; `FMULK` is accepted by float consistency.  The natural
> `f(i+0.5, 2.5)` traces natively; 1.5M calls run in **11.7 ms vs 31.7
> ms** interpreted (~2.7x), now gated by `j4/call_leaf_float_arg`.
> `jit/250` covers add/sub/mul.
>
> **0.324.0 float two-argument leaf (2026-12-07, dev host).**
> `x+y`, `x-y` and `x*y` with both arguments float are inlined with
> FADD/FSUB/FMUL and float guards.  On 1.5M calls `x+y` is **8.4 ms vs
> 31.6 ms** interpreted (~3.8x); mixed int/float arguments fall back.
> `jit/249` covers the three forms and mutation.
>
> **0.322.0 chain product squared (2026-12-07, dev host).**
> `x*k*y*k` with integer shared k folds to `(k*k)*(x*y)`, one ULOAD.
> 1.5M calls run in **9.0 ms vs 47.7 ms** interpreted (~5.3x);
> `jit/245` covers overflow, mutation, tag change and GC.
>
> **0.321.0 chain product (2026-12-07, dev host).**
> `x*k*y` with one captured upvalue is inlined with one ULOAD and two
> multiplies.  On 1.5M calls it is **9.5 ms vs 44.7 ms** interpreted
> (~4.7x); `jit/244` covers overflow, mutation, tag change and GC.
>
> **0.320.0 shared-product fold (2026-12-07, dev host).**
> `x*k*(y*k)` with integer shared k folds to `(k*k)*(x*y)`, one ULOAD.
> On 1.5M calls it is **8.8 ms vs 46.5 ms** interpreted (~5.3x); overflow,
> mutation, tag change and GC are covered by `jit/242`.
>
> **0.319.0 shared add/sub forms (2026-12-07, dev host).**
> The shared integer fold now covers all four `x*k +/- y*k +/- z`
> combinations.  Shared float with subtraction deliberately stays on the
> interpreter to preserve rounding; `jit/239` covers integer overflow,
> mutation, tag change and the float fallback.
>
> **0.318.0 shared three-argument fold (2026-12-07, dev host).**
> `x*k + y*k + z` folds to `(x+y)*k + z` with one ULOAD.  On 1.5M calls
> it is **9.3 ms vs 52.1 ms** interpreted (~5.6x).  `jit/239` covers
> mutation, tag change, overflow and GC.
>
> **0.317.0 shared-affine fold (2026-12-07, dev host).**
> Shared integer upvalues fold `x*k + y*k` / `x*k - y*k` to
> `(x ± y)*k`, removing the second ULOAD.  On 1.5M calls the fold is
> **8.9 ms vs 52.2 ms** interpreted (~5.9x), up from ~2.3x before.
> Integer overflow at maxinteger/mininteger is covered by `jit/238`.
>
> **0.316.0 three-operation forms (2026-12-07, dev host).**
> The remaining three-operation product forms `x+y*z*k`, `x-y*z*k` and
> `x*y*z*k` execute as J4 traces, completing all 18 three-argument/
> one-upvalue combinations.  `jit/234` covers mutation, tag change and GC.
> A 300k-call pass over all 18 generated forms measured **4.1x–4.4x**
> versus the interpreter (best-of-three, warm trace, k=3); no form was
> slower.
>
> **0.315.0 product-first three-argument check (2026-12-07, dev host).**
> The one-upvalue three-argument inliner also accepts `x*k + y*z` and
> `x*k - y*z`; `jit/232` covers both, including k mutation.
>
> **0.314.0 full three-argument matrix (2026-12-07, dev host).**
> All nine `x OP y OP z` integer combinations execute as J4 traces,
> including `x+y*z`/`x-y*z`; `jit/230` runs all nine.
>
> **0.313.0 three-arg/two-upvalue check (2026-12-07, dev host).**
> `x*k + y*c + z` is inlined (12.4 ms vs 51.9 ms, ~4.2x); a missing MMBIN
> skip initially caused CALLEXIT.  `jit/233` covers it.
>
> **0.312.0 three-argument upvalue check (2026-12-07, dev host).**
> `x*k+y+z`, `x+y*k+z` and `x+y+z*k` are inlined (9.2 ms vs 43.9 ms,
> ~4.8x for the first); `jit/232` covers mutation, tag change and GC.
>
> **0.311.0 three-argument leaf check (2026-12-07, dev host).**
> J4 inlines three-parameter integer leaves with two chained arithmetic
> operations (`x+y+z`, `x*y+z`, `x+y-z`).  The first op writes the result
> slot from x,y; the second combines it with z.  On 1.5M calls
> `x+y+z` is **6.2 ms vs 34.5 ms** interpreted (~5.5x); `jit/230` covers
> the three forms.
>
> **0.310.0 shared-upvalue check (2026-12-07, dev host).**
> The two-argument/two-upvalue inliner also accepts a single shared
> upvalue (`x*k + y*k`, `x*k - y*k`, `x*k * (y*k)`) by allowing the same
> GETUPVAL index twice.  `jit/226` covers all three operators, mutation,
> tag change and GC.
>
> **0.309.0 two-arg/two-upvalue check (2026-12-07, dev host).**
> J4 also inlines `x*k + y*c`, `x*k - y*c` and `x*k * (y*c)` with two
> captured numeric upvalues.  `x*k` uses the result slot, `y*c` the dead
> x slot; a failed second load restores the closure.  All three operators
> (and int/float/mixed flavours) execute as traces; `jit/226` covers
> mutation, tag change and GC.
>
> **0.308.0 two-argument upvalue call check (2026-12-07, dev host).**
> J4 inlines two-parameter leaves `x*k+y` and `x+y*k` with one captured
> integer or float upvalue.  The multiply uses the function/result slot
> and the other parameter is the final operand, so no extra scratch slot
> is needed; a bad upvalue tag leaves the closure for the interpreter.
> On 1.5M calls `x*k+y` is **8.7 ms vs 41.8 ms** interpreted (~4.8x);
> mutation, tag change and GC are covered by `jit/226`.
>
> **0.307.0 reversed-affine check (2026-12-07, development host).**
> J4 also accepts `c + x*k`, `c - x*k` and `c * (x*k)` with two captured
> numeric upvalues, including mixed int/float pairs.  The emitted final
> op uses c as the left operand, so subtraction is `c - x*k`; mutation and
> tag-change fallback stay exact in `jit/226`.
>
> **0.306.0 mixed-upvalue affine check (2026-12-07, development host).**
> The affine `x*k+c`/`x*k-c`/`x*k*c` inliner now accepts any integer/float
> mix.  `ULOADI` is typed as an integer producer in the consistency pass,
> so the integer-first/float-second path no longer gets rejected at
> install.  All six mixed combinations (three ops x int-k/float-c and
> float-k/int-c) execute as traces; mutation and tag changes stay exact in
> `jit/226`.
>
> **0.304.0 two-upvalue float check (2026-12-07, development host).**
> The affine `x*k+c` inliner now handles two float upvalues through
> `ULOADF`/`FMUL`/`FADD` as well.  On 1.5M calls the float variant is
> **15.7 ms vs 43.2 ms** interpreted (~2.8x); the integer variant remains
> 9.9 vs 40.2 ms (~4.1x).  Mutation of either upvalue, integer/float tag
> changes and GC are covered by `jit/226`.
>
> **0.303.0 two-upvalue affine call check (2026-12-07, development host).**
> J4 inlines `function (x) return x * k + c end` with two captured integer
> upvalues.  The second load uses the dead argument slot; on failure the
> closure is restored into the function slot before exiting at the CALL pc.
> On 1.5M calls the affine inlined loop is **9.9 ms vs 40.2 ms**
> interpreted (~4.1x); value mutation, tag change and GC are covered by
> `jit/226`.  The first upvalue load reuses the function slot, so no extra
> trace scratch slot is needed.
>
> **J4 bulk-TFOR root check (2026-11-29, development host).**
> With `jit.opt.start("ir=1")` a generic-for loop over the bulk FFI
> iterators is now a J4 root: the trace runs the body natively and calls the
> same VM bulk fast path for each next element.  On 1M elements
> `array_values` sums drop from 11.14/10.86/11.16 ms interpreted to
> 7.60/7.34/7.97 ms for float32/double/int32 (~1.4-1.5x), and the
> `j4/tfor_bulk_sum` benchmark row reports 6.9 ms versus 11.2 ms with the
> JIT off.  On 2M elements the same loop goes from 22.4 to 14.4 ms (1.55x).
> The remaining cost is the per-element helper call, not the body.  Loops
> the recorder cannot express (for example a `%` in the body) and non-bulk
> iterators are unchanged; 8-byte and boolean elements stay on the
> interpreter's bulk path.
>
> **0.258.0 array_number_table check (2026-11-29, development host).**
> `ffi.array_number_table` materialises numeric cdata into a Lua table in
> one C pass, with int64/uint64 converted as in `array_numbers`.  1M
> `int64_t` builds in 9.2 ms; the scratch luatorch int64 `totable` patch
> drops from 509.4 to 9.8 ms (~52x).  The int64 `iter` path is unchanged
> at ~10 ms.
>
> **0.257.0 array_numbers check (2026-11-29, development host).**
> `ffi.array_numbers` materialises scalar numeric arrays as Lua numbers,
> including 8-byte integers.  On 1M `int64_t` its sum is 9.0 ms versus
> 463.5 ms for `array_values` plus a `tonumber` per element; the int64
> `OP_TFORCALL` inline path reads the value without cdata allocation.
> A scratch luatorch int64 tensor patch uses it: `iter` 577.8 -> 10.0 ms
> (57x) and `totable` 509.4 -> 19.6 ms (26x), alongside the existing
> float32/float64/int32 paths.
>
> **0.256.0 inline bulk TFOR check (2026-11-28, development host).**
> The VM now reads the bulk iterator state directly for all scalar kinds
> instead of calling the FFI hook.  1M float32 `array_values` 10.3 -> 9.3 ms
> and `array_iter` 10.6 -> 9.4 ms; int32 index-only 8.2 -> 7.3 ms and
> index+value 15.7 -> 11.3 ms (28%).  Int64 index-only is also inline;
> int64 values and call/return debug hooks still use the regular call.
>
> **Rejected TFOR builtin hooks (2026-11-28).**  Direct `OP_TFORCALL`
> hooks for `next`/`ipairsaux` were tried and reverted: 1M array
> `ipairs` 22.3 -> 22.5 ms and `pairs` 27.8 -> 28.4 ms, so the table
> lookup/`luaH_next` dominates and the C call was already cheap.  The
> `table/ipairs`/`table/pairs` benchmarks now record the baseline.
>
> **0.255.0 direct-type check (2026-11-28, development host).**
> When `type` is the base builtin, Luar no longer installs a wrapper:
> `luaB_type` calls a narrow FFI cdata check for userdata.  1M `type`
> calls drop from 49.7 to 40.8 ms (the stock builtin is ~34 ms under the
> same JIT-off loop), and a luatorch `tensor:iter`/`totable` check from
> 136.3/136.0 to 134.1/133.8 ms.  `tonumber` stays wrapped because its
> builtin path measured slower than the existing fast path.
>
> **0.254.0 field-cache check (2026-11-28, development host).**
> Each struct caches its last direct non-bitfield field name (interned
> `TString*`), offset and type; adding a field invalidates the cache.  A
> two-field interpreted 1M-iteration loop drops from 60.0/63.2 ms to
> 51.0/53.3 ms for read/write (~15%), on top of the existing field fast
> path.  Nested/anonymous and alternating fields are correct (they rescan).
>
> **0.253.0 index-only TFOR check (2026-11-28, development host).**
> The bulk-iterator `OP_TFORCALL` fast path now also covers the
> one-variable `for i in ffi.array_iter(a)` form, where only the index is
> consumed.  1M int32 iterations drop from 30.4 to 8.2 ms (3.7x); the
> two-variable index+value form remains ~15.7 ms and `array_values`
> ~10.2 ms on float32.  All fallback guards are unchanged.
>
> **0.252.0 bulk TFORCALL check (2026-11-28, development host).**
> The interpreter now recognizes the `ffi.array_values`/`ffi.array_iter`
> C closures in `OP_TFORCALL` and produces their result slots directly.
> On 1M float32 `array_values` sums in 10.2 ms (from 17.6) and
> `array_iter` in 10.5 ms (from 19.8), about 10 ns/element and ~13x faster
> than luatorch's `tensor:iter` on the same data.  This is a narrow bulk-
> iterator path, not a generic TFOR trace; 8-byte elements and active
> call/return debug hooks fall back to the regular C call.
>
> **0.251.0 value-iterator check (2026-11-28, development host).**
> `ffi.array_values` is the value-only companion of `ffi.array_iter` for
> `for v in ...` loops.  On 1M float32 it sums in 17.6 ms (17.6 ns/element)
> versus 19.8 ms for the index+value iterator, and ~7.8x faster than
> luatorch's `tensor:iter` on the same data.  Both iterators share the
> single-state implementation and keep the source alive.
>
> **0.250.0 wrapper trim (2026-11-28, development host).**
> `type`/`tonumber` now inspect the value once and only run the heavier cdata
> check for userdata.  On 1M calls `type` drops from 52.3 to 43.9 ms and
> `tonumber` on numbers from ~40 to ~37 ms (strings ~45.7 ms).  On the real
> luatorch tensor `tensor:iter`/`totable` drop from 138.7/144.8 to
> 133.7/137.2 ms on top of the earlier fast paths.
>
> **0.249.0 bulk-iterator check (2026-11-28, development host).**
> `ffi.array_iter` now keeps its base/count/index/type/state in a single
> userdata upvalue (the source cdata is the second upvalue) instead of
> eight upvalues.  A 1M-element float32 sum drops from 36.1 to 19.7 ms
> (~20 ns/element, 1.8x); `ffi.array_totable` is unchanged at ~9 ms.
> The iterator is still ~7x faster than luatorch's `tensor:iter` and keeps
> the source array alive; manual/independent/exhaustion semantics are
> covered by tests/ffi/315.
>
> **0.248.0 string.format check (2026-11-28, development host).**
> When `string.format` is still the base builtin, the FFI wrapper calls
> the formatter directly after its cdata rewrite, avoiding the
> `lua_call`/registry round trip.  The 50,000-call `string/format` gate
> workload drops from 35.2 to 30.7 ms (~13%), and argument errors now name
> `format` instead of `?`, matching stock Lua.  Cdata formatting and user
> overrides are unchanged.
>
> **0.247.0 type/tonumber check (2026-11-28, development host).**
> When the globals are still the builtins at FFI install time, the wrappers
> avoid the original `lua_call`: 1M `type` calls drop from 84.2 to 47.2 ms,
> one-argument `tonumber` on numbers from 108.6 to 39.7 ms and on strings
> from 112.2 to 49.5 ms.  Cdata `tonumber` is unchanged.  On the real
> luatorch tensor `tensor:iter`/`totable` drop from 175.1/185.8 ms to
> 136.9/144.3 ms on top of the index fast paths.  User overrides of
> `type`/`tonumber` keep the original path.
>
> **0.246.0 cdata-field check (2026-11-28, development host).**
> The same VM hooks now handle direct numeric struct/union fields and
> pointer-to-struct fields (non-bitfield bool/enum/1/2/4-byte integer and
> float/double).  On a two-field struct an interpreted 1M-iteration
> read/write loop drops from 221.5/251.3 ms to 56.7/54.8 ms (3.9x/4.6x).
> Bitfields, 8-byte, aggregate and missing fields stay on the regular path.
>
> **0.245.0 cdata-write check (2026-11-28, development host).**
> The symmetric write fast path skips `__newindex` for Lua boolean/number
> assignments to bool/enum/1/2/4-byte integer/float/double cdata array and
> pointer elements.  An interpreted 1M-element `int32_t` fill drops from
> 131.2 to 26.1 ms and a `double` fill from 126.7 to 25.4 ms (5.0x each);
> the read path is unchanged (29.6 -> 28.3 ms, noise).  Cdata scalar,
> string, nil, 8-byte, aggregate, metatype and non-cdata cases stay on the
> regular conversion path.
>
> **0.244.0 cdata-index check (2026-11-28, development host).**
> Successful numeric reads from cdata arrays/pointers now take a VM fast
> path instead of the `__index` C call.  On 1M elements an interpreted
> `int32_t` sum drops from 120.4 to 25.3 ms (4.8x) and a `double` sum from
> 116.8 to 21.2 ms (5.5x).  On the real luatorch 0.34 tensor,
> `tensor:iter` drops from 292.8 to 182.1 ms and `tensor:totable` from
> 292.7 to 184.4 ms (1.6x each); direct `p[i]` over the tensor storage
> drops from 134.8 to 36.2 ms (3.7x).  Simple J2-compiled array loops
> already read at ~1.7 ns and are unchanged; error, 8-byte, aggregate,
> metatype and non-cdata cases stay on the regular path.
>
> **0.243.0 bulk-array check (2026-11-28).**  On a 1M-element float32
> luatorch tensor, `ffi.array_iter` sums in 39.6 ms versus 288.6 ms for
> `tensor:iter`, and `ffi.array_totable` materialises the table in 5.65 ms
> versus 297.1 ms for `tensor:totable` (7.3x and 52x).  The helpers are
> additive and do not change direct indexing; a J2 numeric loop remains
> faster for plain arrays.
>
> **0.242.0 consumer and gate check (2026-11-28, development host).**
> The `luatorch` Lua layer (0.34.0 over libtorch 2.5.1) runs end to end
> under Luar after two source-compatibility fixes in a scratch copy: a
> two-function `bit` shim (Luar intentionally has no `bit` library) and
> parenthesized `require` calls where a table constructor relied on
> LuaJIT's single return value.  With libtorch doing the work, kernel-bound
> operations are at LuaJIT parity: `add` 1M 0.99x, `matmul 512` 1.00x,
> `sum` 1M 1.08x, `MLP forward` 0.39x (Luar faster).  Lua-level tensor
> iteration remains the gap: `tensor:iter` 200k 129x, `luafun` map+reduce
> 36x, `tensor:totable` 21x slower than LuaJIT.  These are consumer
> checks, not release gates.
>
> The new `make bench-gate` corpus measured, against stock Lua on the same
> host: `numeric/int_sum` 0.11x, `float_loop` 0.24x, `float_sum` 0.19x,
> `table/array` 0.13x, `object/method` 0.01x and `object/metatable` 0.02x
> after the native `__index` multiplier specialization (the raw-sum tint
> used to claim that loop first and left it interpreted at 1.81x).  The
> remaining interpreted call-heavy rows (`string/format` 1.23x,
> `coroutine/ping_pong` 1.29x, `numeric/fib` 1.19x) pay the per-backedge
> check; the gate records them as known losses.

> **0.210 check (2026-11-24, development host).**  New default-tier cdata
> paths were measured on 2M-element arrays (`os.clock`, best of three, J2
> on versus off).  An `enum`-element sum dropped 332 -> 6.5 ms (~51x), a
> `_Bool` constant fill 348 -> 2.1 ms (~166x), a `_Bool` key fill 343 ->
> 1.1 ms, and an in-place update through a closure upvalue 702 -> 9.4 ms
> (~75x).  These are shared-host microchecks, not release gates; bool
> updates that load an element and narrower J4 pointer fields remain
> interpreter-side by design.
>
> **0.207 check (2026-11-24, development host).**  New default-tier cdata
> stores and the C type-name cache were measured on 20M-element arrays
> (`os.clock`, J2 on versus off) and with a 200k-call type lookup loop.
> `int64_t` fill 3520 -> 74 ms (48x), `uint64_t` fill 3477 -> 78 ms (45x),
> `d[i] = b[i] * 2.5` 6394 -> 84 ms (76x), `d[i] = b[i] / c[i]`
> 9692 -> 105 ms (92x), and `int32_t` `d[i] = b[i] + 3` 6659 -> 117 ms
> (57x).  A cached `ffi.sizeof("int[1]")` lookup took 62 ms per 200k calls
> versus 945 ms when every spelling was new (15x); `ffi.typeof` showed
> 64 versus 954 ms.  These are shared-host microchecks, not release gates.

> **0.206 check (2026-11-23, development host).**  The default J2 tier now
> writes bounded cdata arrays as well as reducing them.  On a 2M-element
> `int32_t[?]` microcheck, fill (`a[i] = 7`) measured about 288 ms
> interpreted versus 7 ms native, element copy (`a[i] = b[i]`) 528 ms versus
> 8 ms, two-source add (`a[i] = b[i] + c[i]`) 804 ms versus 11 ms, and
> in-place multiply (`a[i] = a[i] * 2`) 613 ms versus 13 ms.  `os.clock`
> timings on a shared laptop-class host, not release gates; the J4 corpus
> still uses the opt-in `ir=1` tier.

> **0.201 check (2026-11-23, development host).**  J2 now rejects loops
> whose carried slots change type and no longer trusts a float limit in the
> fast `while` peephole; J4 rejects mixed float/integer traces instead of
> emitting them.  These are correctness decisions, not performance claims.
> `make bench-jit` reports `j4/int_sum` 2.78x, `j4/multi_table` 6.23x,
> `j4/long_loop` 4.03x, `j4/float_addi` 2.11x, `j4/call_leaf` 8.66x and
> `j4/call_exit` 0.60x (JIT on versus off) on the shared development host.
> The new three-array sum intrinsic is not in the `bench-jit` corpus; a
> 2M-element `a[i]+b[i]+c[i]` microcheck measured about 1.02x over the
> interpreter, so it is recorded as coverage rather than a speed headline.

> **0.204 check (2026-11-23, development host).**  The default J2 tier now
> runs bounded cdata array reductions.  A 2M-element
> `ffi.new("double[?]")` sum measured 239 ms interpreted versus 2.2 ms
> native, and the `int[?]` form 249 ms versus 2.1 ms after constant-size
> element loads replaced a per-element variable-size `memcpy`.  Two million
> repeated `ffi.C.abs` lookups dropped from 960 ms to 476 ms with the new
> per-namespace function-symbol cache.  These are microchecks on a shared
> laptop-class host, not benchmark gates; the `j4` corpus still uses the
> opt-in `ir=1` tier.

# Luar performance baseline

> **0.196 refresh (2026-11-22, development host).**  Best CPU milliseconds
> in the usual harness.  Mandelbrot now compiles its inner `while` loop
> after the outer loop is rejected: `numeric/mandel` 20.9 → **13.5 ms**
> (~1.55x), still short of the 3x gate.  `table/new_clear` uses the new
> in-place C clear and measures **3.5–4.2 ms** (previously ~10.3 ms).
> J4 scalar FFI calls drop the per-call `ffi_prep_cif`: `ffi_ccall3dd`
> 30.8 → 22.5 ms, `ffi_ccall2dd` 29.1 → 20.6 ms, `ffi_faddi_call`
> 25.0 → 16.1 ms.  These are microbenchmarks on a shared laptop-class
> host, not application claims; regenerate with `./bench/compare.sh`.

> **0.155 refresh (2026-11-22, `./bench/compare.sh`, Ryzen 3 7320U).**
> Best CPU milliseconds; `x` relative to stock Lua 5.5.1.
>
> | benchmark | Lua 5.5 | Luar 0.155 | Luar x | LuaJIT 2.1 | LuaJIT x |
> | --- | ---: | ---: | ---: | ---: | ---: |
> | numeric/int_sum | 35.35 | **4.02** | 0.11 | 5.95 | 0.17 |
> | numeric/float_sum | 8.49 | **1.53** | 0.18 | 1.48 | 0.17 |
> | numeric/product | 17.89 | **2.99** | 0.17 | 2.94 | 0.16 |
> | numeric/fib | 13.43 | 15.34 | 1.14 | 1.40 | 0.10 |
> | table/array | 34.93 | **3.81** | 0.11 | 12.96 | 0.37 |
> | table/hash | 11.96 | 5.31 | 0.44 | 3.58 | 0.30 |
> | j4/ffi_faddi_call | n/a | **20.78** | - | n/a | - |
> | j4/ffi_ccall3dd | n/a | **31.21** | - | n/a | - |
> | j4/ffi_ccall2dd | n/a | **32.66** | - | n/a | - |
> | j4/ffi_ccall2ii | n/a | 139.03 | - | n/a | - |
>
> Integer/table-array loops remain far ahead of stock Lua; FADDI-backed
> native calls run near the plain double-call forms.

> **0.129 refresh (2026-11-22, `./bench/compare.sh`, Ryzen 3 7320U).**
> Best CPU milliseconds; `x` relative to stock Lua 5.5.1.
>
> | benchmark | Lua 5.5 | Luar 0.129 | Luar x | LuaJIT 2.1 | LuaJIT x |
> | --- | ---: | ---: | ---: | ---: | ---: |
> | numeric/int_sum | 35.48 | **3.99** | 0.11 | 5.99 | 0.17 |
> | numeric/float_sum | 8.52 | **1.52** | 0.18 | 1.48 | 0.17 |
> | numeric/product | 17.62 | **2.96** | 0.17 | 2.95 | 0.17 |
> | numeric/fib | 13.42 | 15.42 | 1.15 | 1.40 | 0.10 |
> | table/array | 33.97 | **3.80** | 0.11 | 12.00 | 0.35 |
> | table/hash | 9.19 | 5.17 | 0.56 | 3.56 | 0.39 |
> | string/concat | n/a in this run | - | - | - | - |
>
> `j4/ffi_faddi_call` (FADDI argument to a native `fabs` call) records
> 24.93 ms, `j4/ffi_ccall2ff` (`hypotf(3.0, 4.0)`) 26.08 ms, and
> `j4/ffi_ccall2ff_loop` (`hypotf(i, i)`) 30.70 ms and
> `j4/ffi_ccall2ff_mixed` (`hypotf(i, x)`) 28.01 ms in recent runs.
>
> These remain microbenchmarks.  Luar wins the integer/table-array loops,
> ties `product`, and loses recursive `fib` and hash insertion.


> **J4 additions (0.109–0.110).**  The corpus includes `j4/float_addi`
> (`s = s + (v + 1)` through `FADDI`) and `j4/long_loop` (a 220-statement
> loop body).  On the development host `make bench-jit` measured
> **1.50x** for `float_addi` and **4.13x** for `long_loop`, JIT-on versus
> JIT-off.  These are microbenchmarks, not wall-clock claims.


> **0.98 snapshot (2026-11-21, `./bench/compare.sh`, Ryzen 3 7320U).**
> Best CPU milliseconds; `x` is relative to stock Lua 5.5.1.  This is a
> microbenchmark corpus, not an application claim.
>
> | benchmark | Lua 5.5 | Luar 0.98 | Luar x | LuaJIT 2.1 | LuaJIT x |
> | --- | ---: | ---: | ---: | ---: | ---: |
> | numeric/int_sum | 37.83 | **4.27** | 0.11 | 6.06 | 0.16 |
> | numeric/float_loop | 27.78 | 6.97 | 0.25 | 3.35 | 0.12 |
> | numeric/product | 18.07 | 3.12 | 0.17 | 3.14 | 0.17 |
> | numeric/float_sum | 9.09 | **1.55** | 0.17 | 1.50 | 0.17 |
> | numeric/fib | 13.99 | 15.22 | 1.09 | 1.37 | 0.10 |
> | numeric/mandel | 21.89 | 20.55 | 0.94 | 1.49 | 0.07 |
> | table/array | 35.33 | **3.82** | 0.11 | 12.86 | 0.36 |
> | table/hash | 11.36 | 7.67 | 0.68 | 3.88 | 0.34 |
> | string/concat | 7.09 | 6.73 | 0.95 | 14.99 | 2.11 |
> | object/closures | 44.49 | **0.38** | 0.01 | 1.16 | 0.03 |
>
> Luar wins integer/float-sum/table-array loops against LuaJIT on this host,
> ties `product`, and loses recursive `fib`/`mandel`, float-loop and hash
> cases.  Full rows and caveats are regenerated with `./bench/compare.sh`;
> benchmark output stays under `tests/tmp/`.


> The measured tables below are the historical 0.1 interpreter baseline.
> Current releases add the default J2/J3 loop JIT and the opt-in J4 tracing
> IR; regenerate current numbers with `./bench/compare.sh`, including the
> Luar-only `j4` corpus group.

> **J2 update (2026-11-17, later the same day).**  The x86-64 loop JIT
> compiles hot `for` loops whose bodies are numeric register arithmetic
> (MOVE/LOADI/LOADF/LOADK/ADDI/ADD/SUB/MUL/DIV and the K variants), mixing
> int and double operands with guards.  In the same harness,
> `numeric/int_sum` dropped from ~35 ms to **3.9 ms** (0.11x stock Lua,
> faster than LuaJIT's 5.9 ms), and `numeric/float_loop` from ~27 ms to
> **6.8 ms** (0.25x stock; LuaJIT is 3.0 ms) after register-cached
> `acc + i`, `acc + i * const`, `acc + i * i` and simple `while` fast
> paths.  `fib` is not compiled (calls); `mandel` remains interpreter-bound
> and is near parity after the `-O3` default.  The tables below are the
> pre-J2 baseline and remain valid for everything the JIT does not compile.
> See the J4 snapshot below for current numbers.  The experimental table JIT is
> opt-in and does not yet beat the interpreter on this corpus.  Re-run
> `make bench-compare` for current numbers.

> **J4 snapshot (2026-11-18, after making `-O3` the default build level;
> `make bench-compare`).**
> Best CPU milliseconds; `x` is relative to stock Lua (lower is faster).
>
> | benchmark | lua | luar | luar x | luajit | luajit x |
> | --- | ---: | ---: | ---: | ---: | ---: |
> | numeric/int_sum | 35.26 | **3.91** | 0.11 | 5.87 | 0.17 |
> | numeric/float_loop | 27.43 | **6.85** | 0.25 | 3.16 | 0.12 |
> | numeric/float_div | 10.28 | **6.36** | 0.62 | 6.36 | 0.62 |
> | numeric/float_sum | 8.33 | **1.52** | 0.18 | 1.47 | 0.18 |
> | numeric/product | 17.71 | **2.94** | 0.17 | 2.94 | 0.17 |
> | numeric/lin_sum | 53.01 | **3.92** | 0.07 | 5.97 | 0.11 |
> | numeric/square_sum | 56.97 | **3.92** | 0.07 | 5.93 | 0.10 |
> | numeric/repeat_sum | 47.65 | **1.96** | 0.04 | 7.83 | 0.16 |
> | numeric/while_sum | 59.88 | **1.96** | 0.03 | 7.83 | 0.13 |
> | numeric/fib | 13.39 | 13.61 | 1.02 | 1.47 | 0.11 |
> | numeric/mandel | 20.90 | 21.22 | 1.02 | 1.42 | 0.07 |
> | table/array | 24.94 | **4.70** | 0.19 | 8.60 | 0.34 |
> | table/hash | 8.94 | **3.63** | 0.41 | 3.51 | 0.39 |
> | table/new_clear | 16.34 | **10.28** | 0.63 | 2.16 | 0.13 |
>
> The register-cached fast paths are the source of the integer, float,
> product, linear, square, repeat, while, float division and float sums;
> `table/new_clear` is
> faster through the Luar extension/interpreter path.  `fib` is unchanged because calls are not
> compiled; `mandel` is now at parity.  Default raw table fill/sum intrinsics
> make `table/array` about 0.18x stock Lua and `table/hash` about 0.44x.
> Simple upvalue-accumulator calls, one-parameter leaf arithmetic calls,
> one-field `self:add` methods and `__index` multiplier loops are inlined.
> `object/closures`, `object/method`, `object/metatable`,
> `object/leaf_call`, `object/leaf_chain`, `object/leaf_twoarg`,
> `object/leaf_threearg`, `object/leaf_branch`,
> `object/leaf_twoarg_branch` and `object/leaf_fourarg` are all faster than
> stock Lua; the first four also beat LuaJIT.  Generic table JIT remains
> opt-in; arbitrary method dispatch and general calls still interpret.  Preallocating the fill array from the loop's
> remaining count was also tested; it did not make the native fill faster than
> the interpreter, so it was not kept.  `-O3` (the default from this build)
> improved the interpreter path without changing semantics.  The official suite, ASan and the whole test
> matrix pass at this revision.  `make JIT=0` now genuinely rebuilds the
> interpreter-only binary (previously the `JIT` alias was ignored).

Measured on 2026-11-17 (America/Sao_Paulo) against stock Lua 5.5.1 and
LuaJIT 2.1, on the machine described below.  These are the pre-J2 baseline
numbers (interpreter, no FFI); they remain the honest starting point that
the tiered JIT improves on, and the J2 note above records the loops that
are now compiled.

## Conditions

| Item | Value |
| --- | --- |
| Host | `Linux machinedr 7.3.0-rc6-1-MANJARO #1 SMP PREEMPT_DYNAMIC Mon, 05 Oct 2026 00:15:36 +0000 x86_64 GNU/Linux` |
| CPU | AMD Ryzen 3 7320U with Radeon Graphics, 8 logical CPUs (4 cores) |
| Compiler | gcc (GCC) 16.2.1 20260810 |
| Luar build | `make` (`make -C src`), `CC=gcc`, `CFLAGS=-O2 -g -Wall -Wextra -DLUA_USE_LINUX` in this pre-J2 baseline; the default is now `-O3`, `LIBS=-lm -Wl,-E -ldl`, `WITH_FFI=0` |
| Luar binary | `Luar 0.1.0 (Lua 5.5.1)`, sha256 `508f45817e158d3c6a04e939d209e2e50ced9cfe15f71a25ef821f0f23162588` |
| Stock Lua | `/usr/bin/lua`, package `lua 5.5.1-1`, `Lua 5.5.1`, sha256 `3eab886a2dcd0f09362ed8fbd8f843b51bf0946270a87e48c46f9edb2e0d8dcb`; `.comment` says GCC 16.1.1 |
| LuaJIT | `/usr/bin/luajit`, package `luajit 2.1.1788856981+c6ffc14-1`, `LuaJIT 2.1.1788856981`, sha256 `573d15af0b8e3c040cb42b2dcba8d77c29d5097e200e27cf3fddbda0def89230` |
| Revision | HEAD `270abe4fc5cf6b218b208511812f20210bf54277`; the build also contained unrelated in-progress FFI edits, not linked with `WITH_FFI=0` |
| Date of run | 2026-11-17 07:59:13 -03:00 |

Core provenance: `lvm.c`, `ltable.c`, `lstrlib.c`, `lstring.c`,
`lobject.c`, `lgc.c`, `lapi.c`, `ldo.c` and `lbaselib.c` are byte-identical
to `vendor/lua-5.5.1/src/` at this revision (zero diff lines).  Only the
CLI (`lua.c`) differs.  Luar's runtime differences are additive
(`luar_lib.c`, `luar_jit.c`), so the VM behaviour measured
here is upstream Lua 5.5.1 behaviour.

The machine is shared and laptop-class: another agent was building in the
same checkout during the measurement, desktop processes were active, and
the CPU throttles roughly 10-20%.  The load average was roughly 2-3 on 8
logical CPUs while the runs were being made.

## Method

```sh
# Build and snapshot (compare.sh copies src/luar before timing).
make build

# 4 passes for stability; compare.sh defaults to 2.
REPEAT=7 WARMUP=3 PASSES=4 \
  OUT=tests/tmp/bench-results-4pass.md \
  ./bench/compare.sh
```

The measurements above used a private snapshot of that build (sha256
`508f45817e158d3c6a04e939d209e2e50ced9cfe15f71a25ef821f0f23162588`);
`BUILD=0 LUAR_BIN=<that binary>` reproduces the exact interpreter.

`bench/compare.sh` runs every benchmark in a **fresh interpreter process**
for each of stock Lua 5.5.1, Luar, LuaJIT 2.1 with the JIT on, and LuaJIT
2.1 with `-joff`.  For each benchmark and interpreter:

1. run once for the expected result, then 3 warmup runs;
2. run a pilot to choose a batch so one timed sample lasts about 20 ms
   (1..200 runs; time is always divided by the batch);
3. collect 7 timed CPU samples (`os.clock()`, i.e. CPU time), with
   `collectgarbage("collect")` before each sample and outside the timer;
4. report the best and the median of all pooled samples.  Four passes
   were run, reversing interpreter order on even passes, giving 28
   samples per benchmark and interpreter.  `x` factors are ratios of best
   CPU times; the table also shows medians.

Wall time is sampled once per benchmark around the first timed sample
with `date +%s%N` (fallbacks: `/proc/uptime`, then `os.clock()`).  It is
a sanity check only; the ratios use CPU time because the host is shared.
Wall clock ran about 1.05-1.6x the CPU figure depending on allocation and
GC activity; allocation-heavy `table/hash` was the worst case at roughly
1.9-2.1x.  The raw JSON contains both.

The comparison itself has no pass/fail gate; `make bench-gate` runs a
curated subset with the limits in `bench/bench.lua` and exits non-zero on
a missing benchmark or a regression.  Missing features are reported as
`n/a` (`string.pack` under LuaJIT 2.1) and broken runs would be reported
as `error`; none occurred in this run.

## Results

Best (median) CPU milliseconds per fixed-size run, best-of-28 samples.
`x` = time relative to stock Lua; lower is faster.  `n/a` means the
interpreter does not provide the feature.

| benchmark | lua | luar | luar x | luajit | luajit x | luajit -joff | -joff x |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| numeric/int_sum | 37.30 (38.92) | 32.30 (34.29) | 0.87 | 6.01 (6.33) | 0.16 | 25.49 (27.44) | 0.68 |
| numeric/float_loop | 28.26 (29.90) | 26.84 (28.75) | 0.95 | 3.18 (3.32) | 0.11 | 16.73 (17.69) | 0.59 |
| numeric/fib | 13.65 (13.90) | 13.90 (14.57) | 1.02 | 1.39 (1.53) | 0.10 | 8.91 (9.45) | 0.65 |
| numeric/mandel | 21.78 (22.65) | 22.66 (23.86) | 1.04 | 1.42 (1.48) | 0.07 | 11.25 (11.50) | 0.52 |
| table/array | 26.07 (28.60) | 26.39 (28.67) | 1.01 | 9.30 (10.71) | 0.36 | 20.02 (21.81) | 0.77 |
| table/hash | 11.47 (18.22) | 11.47 (18.49) | 1.00 | 3.75 (4.39) | 0.33 | 4.36 (4.92) | 0.38 |
| table/new_clear | 16.82 (17.91) | 12.97 (15.43) | 0.77 | 2.39 (2.78) | 0.14 | 5.88 (6.09) | 0.35 |
| string/concat | 7.00 (7.49) | 7.14 (7.71) | 1.02 | 15.57 (16.14) | 2.22 | 18.41 (19.87) | 2.63 |
| string/format | 29.18 (31.09) | 31.63 (33.79) | 1.08 | 5.87 (6.49) | 0.20 | 9.81 (10.35) | 0.34 |
| string/gsub | 24.67 (26.03) | 27.62 (29.16) | 1.12 | 24.79 (26.31) | 1.00 | 24.23 (25.70) | 0.98 |
| string/pack | 25.37 (26.91) | 27.95 (29.56) | 1.10 | n/a | n/a | n/a | n/a |
| object/closures | 33.13 (34.32) | 32.63 (34.33) | 0.98 | 1.16 (1.19) | 0.03 | 21.64 (22.69) | 0.65 |
| object/method | 33.37 (35.76) | 32.60 (34.96) | 0.98 | 0.80 (0.82) | 0.02 | 23.62 (24.70) | 0.71 |
| object/metatable | 31.72 (33.56) | 36.79 (38.11) | 1.16 | 0.99 (1.02) | 0.03 | 23.97 (25.06) | 0.76 |
| coroutine/ping_pong | 29.27 (30.12) | 30.66 (32.02) | 1.05 | 8.68 (9.42) | 0.30 | 8.36 (8.88) | 0.29 |
| varargs/select | 29.37 (30.56) | 33.22 (34.93) | 1.13 | 1.74 (1.83) | 0.06 | 14.41 (14.65) | 0.49 |

Throughput, from the best CPU sample (runs/second):

| benchmark | lua | luar | luajit | luajit -joff |
| --- | ---: | ---: | ---: | ---: |
| numeric/int_sum | 26.8 | 31.0 | 166.4 | 39.2 |
| numeric/float_loop | 35.4 | 37.3 | 314.6 | 59.8 |
| numeric/fib | 73.3 | 71.9 | 717.5 | 112.2 |
| numeric/mandel | 45.9 | 44.1 | 703.6 | 88.9 |
| table/array | 38.4 | 37.9 | 107.5 | 50.0 |
| table/hash | 87.2 | 87.2 | 267.0 | 229.6 |
| table/new_clear | 59.4 | 77.1 | 417.7 | 170.0 |
| string/concat | 142.8 | 140.0 | 64.2 | 54.3 |
| string/format | 34.3 | 31.6 | 170.3 | 101.9 |
| string/gsub | 40.5 | 36.2 | 40.3 | 41.3 |
| string/pack | 39.4 | 35.8 | n/a | n/a |
| object/closures | 30.2 | 30.6 | 865.4 | 46.2 |
| object/method | 30.0 | 30.7 | 1260 | 42.3 |
| object/metatable | 31.5 | 27.2 | 1010 | 41.7 |
| coroutine/ping_pong | 34.2 | 32.6 | 115.2 | 119.6 |
| varargs/select | 34.0 | 30.1 | 576.1 | 69.4 |

Geometric means of best-CPU time ratios (lower/faster than Lua is good):

| comparison | geomean | speedup | benches |
| --- | ---: | ---: | ---: |
| Luar / Lua 5.5.1 | 1.013 | 0.99x (1.3% slower) | 16 |
| LuaJIT -joff / Lua 5.5.1 | 0.609 | 1.64x faster | 15 |
| LuaJIT JIT-on / Lua 5.5.1 | 0.149 | 6.69x faster | 15 (no `string.pack`) |

By group (speedup over stock Lua, same data):

| group | Luar | LuaJIT -joff | LuaJIT JIT-on |
| --- | ---: | ---: | ---: |
| numeric | 1.03x | 1.65x | 9.54x |
| table | 1.09x | 2.14x | 3.92x |
| string | 0.93x | 1.05x | 1.31x |
| object | 0.96x | 1.42x | 33.74x |
| coroutine | 0.95x | 3.50x | 3.37x |
| varargs | 0.88x | 2.04x | 16.92x |

## Interpretation

### Luar vs stock Lua 5.5.1

They are the same VM, and the aggregate result for this 0.155-era snapshot
says so: Luar is 1.3% slower on the best-CPU geometric mean over the 16
benchmarks, i.e. parity within the noise of this host.  The current tree's
per-backedge JIT cost is larger on call-heavy interpreted loops; see the
0.242.0 note at the top of this file for those measurements.  Individual
rows in the snapshot still move by up to 16% in both directions, which is
expected for two different binaries rather than two implementations.

- **Effectively equal (within about 2%):** `numeric/fib` (1.02),
  `table/array` (1.01), `table/hash` (1.00), `string/concat` (1.02),
  `object/closures` (0.98), `object/method` (0.98).
- **Luar slower:** `object/metatable` 1.16x (16%),
  `varargs/select` 1.13x, `string/gsub` 1.12x, `string/pack` 1.10x,
  `string/format` 1.08x, `coroutine/ping_pong` 1.05x, `numeric/mandel`
  1.04x.  These are real for this pair of binaries (see the repeatability
  note below), but they are not caused by semantic changes.
- **Luar faster:** `table/new_clear` 0.77x (23% faster, because Luar
  provides `table.new`/`table.clear` and stock Lua falls back to
  `table.create` plus a Lua-level `pairs()` clear), `numeric/int_sum`
  0.87x, `numeric/float_loop` 0.95x.  The integer/float wins are build
  artefacts, not a Luar optimization: a control build of pristine vendor
  Lua with the same compiler and flags also runs `int_sum` at 0.92x stock
  Lua.
- **What is not different:** the language, VM, table, string and GC
  sources are upstream.  Luar 0.1 cannot be expected to outperform Lua
  5.5 on pure interpreter workloads; it only wins where an extension
  removes work.

The differences are dominated by build layout and compiler version, not
by Luar's additive libraries.  A control build was made from
`vendor/lua-5.5.1/` with the same `-O2 -g -Wall -Wextra` and GCC 16.2.1,
then compared with stock Lua (GCC 16.1.1) and Luar over 5 rounds of 9
samples per benchmark.  Medians of the per-round best times:

| benchmark | stock Lua | vendor, same flags | Luar | Luar / same-flags ref |
| --- | ---: | ---: | ---: | ---: |
| numeric/int_sum | 35.81 | 32.96 (0.92x) | 31.86 (0.89x) | 0.97 |
| numeric/mandel | 21.54 | 22.17 (1.03x) | 22.42 (1.04x) | 1.01 |
| table/hash | 13.28 | 12.79 (0.96x) | 12.55 (0.95x) | 0.98 |
| string/gsub | 23.82 | 28.32 (1.19x) | 27.18 (1.14x) | 0.96 |
| string/pack | 25.17 | 26.97 (1.07x) | 27.53 (1.09x) | 1.02 |
| object/metatable | 31.05 | 34.70 (1.12x) | 37.55 (1.21x) | 1.08 |

The same-flags reference moves in the same direction as Luar for most
workloads (int_sum faster, gsub/metatable/pack slower), even though it
contains no Luar code at all.  Luar stays within 8% of that reference and
within 2-4% on most rows.  The remaining spread is code/data layout,
distribution hardening flags on stock Lua, and GCC 16.1.1 vs 16.2.1.
Therefore: treat differences below about 5% as noise, and do not read
the 13-16% rows as a Luar regression until they are reproduced with
identical builds of both runtimes.

### The interpreter gap to LuaJIT

LuaJIT 2.1's interpreter (`-joff`) is not the Lua 5.5 VM.  It is already
1.64x faster than stock Lua across this corpus, and 2-3.5x faster on
hash tables, coroutines, varargs and `string.format`; it is slower on
`string/concat` (0.38x the throughput of Lua 5.5, because LuaJIT interns
all strings) and roughly equal on `gsub`.  So a significant part of the
LuaJIT advantage is interpreter quality and data-structure choices, not
just the JIT.

Luar 0.1 inherits the Lua 5.5 interpreter unchanged, so it starts from
the stock-Lua position.  A Luar JIT has to recover both the ~1.6x
interpreter gap where LuaJIT's interpreter wins **and** the additional
JIT gain on top.  In particular, closures, method dispatch, varargs and
`table/hash` are cases where LuaJIT's interpreter is 1.3-2.6x faster
before any machine code is generated.

### What the JIT must recover

The gap to close is per-workload, and strings are not one workload.
`Luar gap` is Luar best time divided by LuaJIT JIT-on best time: the
factor by which Luar would have to improve to match LuaJIT 2.1 on this
machine.

| workload | LuaJIT JIT-on speedup vs Lua | Luar gap to LuaJIT | reading |
| --- | ---: | ---: | --- |
| numeric/int_sum | 6.21x | 5.4x | hot integer loop; tier-1 target |
| numeric/float_loop | 8.89x | 8.4x | hot FP loop; tier-1 target |
| numeric/fib | 9.79x | 10.0x | call-heavy recursion; needs inlining/guard elimination |
| numeric/mandel | 15.32x | 16.0x | tight FP branch loop; biggest numeric target |
| table/array | 2.80x | 2.8x | allocation + indexed access |
| table/hash | 3.06x | 3.1x | string-key hashing; LuaJIT's interpreter already helps |
| table/new_clear | 7.03x | 5.4x | Luar has the extension, but LuaJIT's JIT compiles the fill |
| string/concat | 0.45x (LuaJIT slower) | 0.46x (Luar already faster) | C-level string building; JIT not the answer |
| string/format | 4.97x | 5.4x | mostly C call overhead/frame handling |
| string/gsub | 1.00x | 1.1x | C pattern matcher; JIT buys almost nothing |
| string/pack | n/a | n/a | absent in LuaJIT 2.1 |
| object/closures | 28.67x | 28.1x | closure calls; inline caches + inlining required |
| object/method | 41.90x | 40.8x | method lookup + call; the largest single gap |
| object/metatable | 31.96x | 37.2x | `__index` call; needs inline-cache/metamethod fast path |
| coroutine/ping_pong | 3.37x | 3.5x | yield/resume must be cheap; interpreter work too |
| varargs/select | 16.92x | 19.1x | vararg packing + `select`; JIT-friendly target |

This is the performance contract the JIT will be judged against.  It
would be dishonest to promise those factors from a first tier: the object
rows (28-42x) and the varargs/fib rows (10-19x) require inlining,
metamethod inline caches and good call-side handling, not just arithmetic
code generation.  The more realistic early wins are the numeric loops
(5-16x) and `table/array`/`table/hash` (3x), with coroutines (~3.5x)
dependent on a redesign of resume/yield that a pure trace JIT does not
provide by itself.  Strings show where a JIT should *not* be spent:
`gsub` is flat, `concat` is already slower under LuaJIT, and `format` is
a C-call boundary workload.

## Repeatability and noise

- **Sampling:** 28 CPU samples per row (4 passes x 7), best and median
  reported.  Best-of-N is an optimistic lower bound; the median is the
  central value under throttling.  Treat 1.00-1.05x as equal.
- **Fresh processes:** each benchmark starts a new interpreter, avoiding
  cross-benchmark GC/JIT/string-table interactions.  Without this, a
  preceding `table/hash` made LuaJIT's `string/concat` appear ~15x
  slower; that was a harness artefact, not a LuaJIT property.
- **A targeted repeatability check** (5 independent process runs, 9
  samples each) gave stable ratios for the largest Luar/Lua gaps:
  `int_sum` 0.885 (0.87-0.89), `metatable` 1.17-1.21,
  `gsub` 1.13-1.14, `pack` 1.09-1.10.  `table/hash` is noisier
  (0.84-1.00 across full runs) because its cost depends on GC state;
  its 4-pass result is 1.00 and should be treated as parity.
- **Thermal drift:** the host throttles 10-20% and was shared with another
  agent's builds and desktop applications.  Even passes reverse the
  interpreter order, and the four passes are pooled.
- **Build sensitivity:** see the control build above.  A different
  compiler, optimisation level, PIE/hardening flags or link order can
  move individual microbenchmarks by 10-20% while the core sources are
  identical.  Do not compare these absolutes with another machine.
- **Wall time** is informative but not used for ratios: it includes
  scheduling, frequency changes, GC in the workload and the spawn of the
  closing timestamp process (~1-2 ms).  For allocation-heavy
  `table/hash` it ran at roughly 1.9-2.1x the best CPU time; for compute
  loops it was ~1.05-1.15x.

## Artefacts and reproduction

- Report: `tests/tmp/bench-results-4pass.md` (not committed).
- Raw JSON and per-run logs: `tests/tmp/bench.1JqOnC/` (not committed;
  `KEEP=1` retains them).
- Corpus and harness: `bench/bench.lua`; methodology: `bench/README.md`.
- Reproduce a similar run with:

```sh
make build
REPEAT=7 WARMUP=3 PASSES=4 ./bench/compare.sh
```

`./bench/compare.sh` by default uses 2 passes and writes
`tests/tmp/bench-results.md`.  The exact numbers above are a snapshot:
other builds, other interpreters on `PATH`, or a different thermal state
will move them.  Regenerate rather than quoting them as constants.

## JIT-on/JIT-off snapshot (2026-11-21, 0.72.0)

`make bench-jit` compares the `j4` group with `LUAR_BENCH_NOJIT=1`
(`REPEAT=3 WARMUP=1 SCALE=0.05`).  The numbers are a report, not a gate.

```
benchmark                           jit      nojit  speedup
j4/call_exit                      0.005      0.002     0.45x
j4/call_leaf                      0.000      0.002     9.27x
j4/call_twoarg                    0.000      0.002     8.04x
j4/ffi_ccall0                     0.006      0.010     1.70x
j4/ffi_ccall1dd                   0.002      0.006     4.19x
j4/ffi_ccall1dd_cgetf             0.009      0.008     0.86x
j4/ffi_ccall2dd                   0.002      0.006     3.68x
j4/ffi_ccall2di                   0.002      0.006     3.49x
j4/ffi_ccall2ii                   0.007      0.012     1.65x
j4/ffi_ccall3dd                   0.002      0.007     3.51x
j4/ffi_cdata_copy                 0.001      0.010    20.23x
j4/ffi_cdata_read                 0.014      0.015     1.06x
j4/float_table                    0.000      0.001     2.00x
j4/hash_insert                    0.000      0.000     2.62x
j4/int_sum                        0.001      0.003     5.27x
j4/multi_table                    0.001      0.005     7.87x
j4/table_hash_side                0.001      0.002     1.43x
j4/table_read                     0.000      0.001     2.59x
```

`call_exit` is slower with the tracer because the loop still exits at the
CALL and pays the native entry/exit cost.  It is retained as a visible
regression rather than hidden; no hard threshold is applied.
