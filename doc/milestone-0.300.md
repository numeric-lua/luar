# Luar 0.300 milestone

Luar 0.300.0 was released on 2026-12-04.  This page records the runtime
state at that tag: the Lua base, the FFI surface, the JIT tiers and
`jit.util`, the verification matrix that was run, and the limitations that
remain.  It is a snapshot, not a compatibility promise for later 0.3xx
releases; `CHANGELOG.md` and the per-release notes remain the release
record.

## Lua 5.5.1 base

- `vendor/lua-5.5.1/` is a pristine upstream snapshot; `src/` carries the
  Luar modifications, tracked by `tools/upstream-check.sh` against
  `tools/upstream-baseline.txt`.
- Language, standard library, bytecode format, C API and module ABI are Lua
  5.5.1's.  `luar`/`luarc` are drop-in for `lua`/`luac` 5.5.1, and a stock
  5.5 C module loads unchanged.
- Lua 5.5 only, by construction: no `LUA_COMPAT_*` switches, `global` is a
  reserved word, and `unpack`, `module`, `setfenv`, `loadstring`, `newproxy`
  and the `bit` library are absent.  There is no 5.1–5.4 compatibility mode.
- Identity: `luar.version == "0.300.0"`, `luar.lua_version == "Lua 5.5.1"`,
  and `luar.features = {ffi = <bool>, table = true, jit = <bool>}`.
  `require("jit")`, `require("jit.util")`, `require("table.new")` and
  `require("table.clear")` are supported modules.
- Distribution: `luar`, `luarc`, `libluar.a`, `libluar.so.0.300.0` (SONAME
  `libluar.so.0`), `luar.pc`, and a man page; `make install`/`uninstall` and
  the reproducible `git archive` tarball (`make dist`/`test-dist`) work.

## FFI surface (`WITH_FFI=1`)

The FFI is opt-in and loads libffi with `dlopen`, so the binaries do not
link against it.

- **Declarations**: typedefs, structs/unions (anonymous, nested and
  bitfield members), enums and their constants, pointers, fixed and
  variable-length arrays, function types, and `extern` globals.
  `__attribute__((packed))`/`aligned(n)` on types and fields, and
  `#pragma pack`, control layout.
- **Preprocessor**: object- and function-like `#define`/`#undef`,
  `#ifdef`/`#ifndef`/`#if`/`#elif`/`#else`/`#endif`, variadic macros,
  token pasting, stringification, backslash-newline splicing, `#error`,
  and quoted/angle includes resolved locally with depth and size limits.
- **cdata**: `ffi.new` (scalars, arrays, VLAs, structs/unions with table,
  string and positional initializers), `ffi.cast`, `ffi.typeof`,
  `ffi.istype`, `ffi.sizeof`, `ffi.alignof`, `ffi.offsetof`, `ffi.string`,
  `ffi.copy`, `ffi.fill`, `ffi.gc` and `ffi.metatype` (including arithmetic,
  bitwise, comparison, length, pairs and default-`__gc` dispatch).
- **Calls**: fixed and variadic calls through libffi (with LuaJIT's default
  argument promotions), struct/union by-value arguments and returns,
  `int64_t`/`uint64_t` wrap-around and comparisons, packed integer calls
  and returns plus packed-argument callbacks on x86-64, unions to 8 MiB by
  value, `_Bool` scalar conversions, and TLS globals through
  `ffi.C`/`ffi.load`.
- **Callbacks**: `ffi.callback`/`ffi.callback_error` with `cb:set`/`cb:free`;
  a Lua function passed where a C function pointer is expected becomes a
  callback for the duration of the call.
- **Namespaces**: `ffi.C`, `ffi.load(name[, global])`, `ffi.errno`,
  `ffi.NULL`, `ffi.abi`, `ffi.os`, `ffi.arch`; repeated function lookups
  return stable cdata, and the namespace keeps its `dlopen` handle alive
  while derived cdata is reachable.
- **Bulk array access** (a Luar extension): `ffi.array_iter`,
  `ffi.array_totable`, `ffi.array_values`, `ffi.array_numbers`,
  `ffi.array_fill`, `ffi.array_string`, `ffi.array_cstring` and
  `ffi.array_number_table`.

Known FFI limitations are listed at the end of this page and in
`doc/ffi.md`; `doc/compatibility.md` records every intentional deviation
from LuaJIT.

## JIT tiers and `jit.util`

The interpreter is always the semantic authority; a compiled path runs only
when it is observationally equivalent.

- **J1 recorder**: hot-backedge counters per `Proto`, bytecode snapshots,
  `jit.stats`/`trace`/`traces`/`ir`, `jit.dump("t"/"i")`, `jit.flush`,
  `jit.off`, `jit.opt.start("hotloop=N")` and epoch-based invalidation.
- **J2/J3 (x86-64)**: a loop-level native continuation for integer- and
  float-controlled `for`, simple `while` and `repeat ... until` loops over
  a whitelisted numeric body, with tag guards, guarded exits and call
  inlining.  Raw array/table fill, sum and copy intrinsics run by default;
  generic table emission is behind `jit.opt.start("table=1")` and the
  partial-call tier behind `"call=1"`.
- **J4 (opt-in `ir=1`)**: a tracing IR with integer/float table roots,
  K-ops, multi-table bodies, interior array→hash side traces, CALL exits,
  depth/cycle accounting, guard-exit side linking, interpreter safepoint
  yields, and fused in-place int64 array arithmetic (signed/unsigned,
  shifts and unary ops).  It roots integer-controlled `for` loops and falls
  back to J2 for other backedges; 64-bit cdata struct fields stay on the
  J2/interpreter paths.
- **Control and introspection**: `jit.on/off/flush/dump/status/stats/trace/
  traces/ir/opt` and a partial `jit.attach` (`flush` callbacks plus
  deferred `trace` events).  `jit.util` provides `traceinfo`, `funcinfo`,
  `funcbc` and `funcuvname`; `jit.profile`, `jit.security` and IR /
  constant-pool / machine-code introspection are not implemented.
- Measured on this tree: about 9x `int_sum`, 5.5x `float_sum`, 1.6x
  `float_div` and 1.5x `mandel` over stock Lua 5.5.1.  The per-backedge JIT
  check costs call-heavy interpreted workloads 1.1–1.3x versus stock Lua;
  `doc/performance.md` records both the wins and those losses.

## Verification matrix

Run on Linux x86-64 at the 0.300.0 tag, from a normal build:

| Gate | Command | Result |
| --- | --- | --- |
| core suites | `make test` | **241** test files, 0 failures; stock-Lua guard 10/10 |
| FFI suite | `make WITH_FFI=1 test` | **483** test files, 0 failures |
| LuaJIT differential | `tests/diff-ffi/run.sh` with the local LuaJIT 2.1 and the Ubuntu 2.1 release build | **54/54** identical on both |
| cdef fuzzer | `make WITH_FFI=1 test-fuzz` | 5000 deterministic cases, ok |
| ASan/UBSan | `tests/asan.sh` | clean; suites + differential + fuzz pass |
| shared library / ABI | `make WITH_FFI=1 shared test-shared` | all checks pass, 167 exported symbols |
| official Lua suite | `tests/upstream/run.sh --jobs 8` | per-file 31/31, canonical harness PASS |
| luatorch suite | `cd ../luatorch && ./scripts/test.sh` (its native LuaJIT) | **1114 passed, 0 failed** |
| luar consumer | `tests/consumer/luatorch.lua` (inside `make WITH_FFI=1 test`) | `consumer/luatorch ok (0.37.0)` |
| release gates | `make release-check`, `make test-dist`, `tools/upstream-check.sh` | clean |

The GitHub Actions CI matrix (gcc/clang, `WITH_FFI` 0/1, `JIT=0`, staged
install, shared-library FFI, ASan and fuzz) and the tag `Release` workflow
are the remote counterparts of this matrix; `doc/testing.md` describes each
suite.

## Known limitations

- **JIT coverage is partial.** J2 compiles a whitelisted set of numeric and
  raw-table loop shapes; general traces, side-exit chains, GC barriers
  inside compiled code, arbitrary calls and 64-bit cdata struct-field
  access stay interpreted or fall back to J2.  J4 is opt-in.  The JIT is
  x86-64 only; other hosts run the interpreter and report
  `jit.status() == false`.
- **The per-backedge check has a cost.** Call-heavy interpreted workloads
  are 1.1–1.3x slower than stock Lua 5.5.1 (`doc/performance.md`).
- **FFI parser scope.** `long double`, `_Complex`, vectors, `_Atomic`,
  `__int128`, `__declspec`, inline asm and attributes other than
  packed/aligned are rejected.  The preprocessor is a documented subset,
  not a full C preprocessor.
- **FFI ABI scope.** Packed by-value shapes outside the documented x86-64
  thunk matrix, non-x86-64 hosted packed thunks, and full macOS ABI
  verification remain open.  Other packed shapes fail clearly instead of
  producing a wrong call.
- **FFI deviations from LuaJIT.** `ffi.copy` promises nothing for
  overlapping ranges; bounds checks for owned arrays are stricter than
  LuaJIT's; `ffi.string` accepts only char pointers/arrays; `ffi.cdef`
  rejects some malformed declarations that LuaJIT tolerates
  (`doc/compatibility.md` lists all of them).
- **Consumer caveat.** The luatorch *test suite* is written for LuaJIT's
  5.1 globals; on Luar it needs an `unpack`/`loadstring` shim and still
  misses LuaJIT-only `math.tanh` and non-char `ffi.string` (1111/1114 with
  those shims).  Luar's supported consumer path is
  `tests/consumer/luatorch.lua`, which passes.
- **Platform coverage.** Linux x86-64 is the fully verified target; the
  macOS CI job is optional (`continue-on-error`), and arm64 has the FFI
  surface but no JIT tier.
- **Lua 5.6** is not released; `doc/lua56-readiness.md` is the adoption
  checklist for the next line.  Luar has no 5.1–5.4 mode by design.
