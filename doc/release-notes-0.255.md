# Luar 0.255 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
keeps the built-in `type` instead of wrapping it.

## Highlights

- **No `type` wrapper for the builtin.**  When `type` is the base function
  at FFI install time, Luar leaves it in place; `luaB_type` asks a narrow
  FFI hook whether a userdata is cdata.  This removes the wrapper C call
  and its registry/`lua_call` work for every `type` call.
- **Measured effect.**  1M `type` calls drop from 49.7 to 40.8 ms (the
  stock builtin is ~34 ms under the same JIT-off loop).  A luatorch
  `tensor:iter`/`totable` check drops from 136.3/136.0 to 134.1/133.8 ms,
  since `canonical_double` calls `type` per element.
- **Override semantics.**  A non-builtin `type` present before FFI still
  gets the wrapper and keeps the old behavior.  Replacing the global after
  FFI now takes over completely, which is the natural Lua behavior.
  `tonumber` remains wrapped because its builtin one-argument path measured
  slower than the wrapper's direct fast path.
- **Coverage.**  `tests/ffi/319_ffi_type_tonumber.lua` covers all standard
  types, cdata/ctype, errors, `tonumber` values/bases and cdata.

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

Local results: 233 core test files, 316 FFI test files, the official Lua
5.5.1 suite 31/31 with canonical PASS, the 5000-case cdef fuzzer,
ASan/UBSan clean, the shared-library checks and the benchmark gate 14/14.
The release tarball reports `Luar 0.255.0`.

## Known limitations

- The `type` hook still checks userdata for cdata on every `type(userdata)`
  call; non-userdata values only pay one `lua_type`.
- The gain on luatorch is small (~1.6%) because `tensor:iter` is dominated
  by the Lua calls and the generic-for path, not only by `type`.
- `tonumber` stays a wrapper; its error messages still name `?` rather
  than the stock function name.
