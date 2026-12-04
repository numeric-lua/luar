# Luar 0.276 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
the introspection subset `jit.util`.

## Highlights

- **`jit.util` exists**, both as `require("jit.util")` (a separate table, as
  in LuaJIT) and as the `jit.util` field:
  - `traceinfo(tr)` returns a table with `nins`, `nk`, `link`, `linktype`
    (`"loop"`) and `nexit` from the recorded trace snapshot; an invalid trace
    number returns no values, matching LuaJIT.
  - `funcinfo(f, pc?)` returns `func`, `params`, `bytecodes`, `gcconsts`,
    `nconsts`, `upvalues`, `currentline`, `isvararg`, `children`, `source`,
    `loc`, `linedefined`, `lastlinedefined` and `stackslots` for Lua
    functions; C functions return `addr`, `upvalues` and `ffid` (Luar has no
    fast-function ids, so `ffid` is 0).
- A new `jit_util` differential case compares the table shape against LuaJIT
  (**35/35**), and `tests/compat/jit_util.lua` covers the fields, the
  separate `require` table, invalid traces and the error paths.
- `doc/compatibility.md` marks `jit.util.*` as partial instead of missing.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **238 core/JIT test files**, **444 FFI test files**, the
LuaJIT guard 35/35, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.276.0`.

## Known limitations

- `traceinfo` reports `nk`/`link`/`nexit` as 0 because the recorder does not
  keep those LuaJIT internals; `linktype` is always `"loop"`.
- `funcinfo` has no `proto` field (LuaJIT's proto userdata has no Luar
  equivalent), and the bytecode/IR/mcode introspection functions
  (`funcbc`, `traceir`, `tracek`, `tracesnap`, `tracemc`, ...) are absent.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed aggregates with floating members are rejected by value; pass them
  by pointer.
