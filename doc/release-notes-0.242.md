# Luar 0.242 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
completes the J2 cdata struct-field matrix, fixes a metatable-loop fallback
that had left an existing specialization dormant, and adds a reproducible
release performance gate.

## Highlights

- **J2 cdata struct fields.**  The default tier now fills, updates, copies
  and reduces 8-byte integer (`int64_t`/`uint64_t`), narrow integer
  (`int32_t`/`int16_t`/`int8_t`), `_Bool`, enum and float/double struct
  fields.  Operands may be constants, cdata scalars, Lua numbers/booleans,
  registers or closure upvalues, and every form preserves sibling fields.
  Mixed integer/float and float/double copies use the interpreter's C
  conversions; signed narrow fields sign-extend; integer fills cover the
  full `uint64_t` range; `_Bool` destinations apply C truth normalization
  and enums use the unsigned 32-bit view.  In-place updates cover the
  arithmetic, bitwise and shift families plus signed/unsigned `//` and
  `%`.  Shapes that cannot be reproduced exactly stay interpreted.
- **FFI field attributes.**  `ffi.cdef` honours field-level
  `__attribute__((aligned(n)))` and `__attribute__((packed))` for offsets,
  struct size and alignment, including aligned bitfields; `aligned` wins
  over `packed` in either order.
- **Metatable multiplier fix.**  A closure-upvalue table with a pure
  `__index = function (_, k) return k * C end` now reaches its native J2
  specialization instead of being claimed by the raw-sum tint, whose
  helper rejects metatables at run time.  `bench/`'s `object/metatable`
  drops from 1.81x slower than stock Lua to **0.02x**.
- **Release performance gate.**  `make bench-gate` runs a curated corpus
  under stock Lua, Luar and LuaJIT with a fixed fresh-process method and
  applies the limits in `bench/bench.lua`; it exits non-zero on a missing
  or regressed benchmark.  A CI job runs it against a stock Lua built from
  the pinned vendor snapshot.  `bench/compare.sh` now preserves the
  current `WITH_FFI`/`WITH_JIT` stamps instead of silently switching an
  FFI tree back to `WITH_FFI=0`.
- **Real consumer coverage.**  `tests/consumer/luatorch.lua` now loads the
  full `luatorch` 0.34 Lua layer (tensor, `nn`, libtorch-backed kernels)
  over the Luar FFI, using test-only shims for the missing `bit` library and
  Lua 5.5's two-value `require`, and still exercises the direct
  `lt_tensor` ABI.  A scratch-copy benchmark measures kernel-bound
  operations at LuaJIT parity (`add` 0.99x, `matmul 512` 1.00x,
  `MLP forward` 0.39x) while Lua-level tensor iteration remains 20-130x
  slower; that gap is the concrete target for the 0.7 FFI-in-traces
  milestone.

## Verification

```sh
make test
make WITH_FFI=1 test
make JIT=0 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-shared
tests/upstream/run.sh --jobs 4
make WITH_FFI=1 test-asan
make bench-gate
tools/upstream-check.sh
make test-dist
```

The local matrix is green: 233 core test files and 311 FFI test files,
the shared-library/ABI checks, the deterministic cdef fuzzer (5000 cases
under both the normal and ASan/UBSan builds), the official Lua 5.5.1
suite (31/31 files, canonical PASS), the release tarball, and the gate
(14/14).  The differential suite remains identical to stock Lua (5/5).
The clean ASan/UBSan build passed the semantic, compat and FFI suites and
the fuzzer with no diagnostics.

## Known limitations

- Lua-level tensor iteration in `luatorch` (iterator/`luafun`/`totable`
  paths) is 20-130x slower than LuaJIT; kernel-bound calls are at parity.
  The FFI pointer read itself is traceable under `ir=1`; closing the gap
  needs `OP_TFORLOOP` roots and Lua-to-Lua call tracing, not more scalar
  intrinsics.
- Call-heavy interpreted loops still pay the per-backedge JIT check:
  `string/format` ~1.23x, `coroutine/ping_pong` ~1.29x and `numeric/fib`
  ~1.19x relative to stock Lua.  The gate records these as known losses.
- 8-byte cdata struct fields remain interpreter-side in the opt-in J4
  tracing tier; the default J2 tier handles them.
- Packed by-value shapes outside the x86-64 thunk matrix and non-x86-64
  hosted packed thunks remain unsupported; see `doc/ffi.md`.
