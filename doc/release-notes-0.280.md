# Luar 0.280 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
aligns `ffi.offsetof` with LuaJIT for absent members.

## Highlights

- **`ffi.offsetof` returns `nil` for a missing member** instead of raising an
  error, matching LuaJIT.  The same applies to a missing member in a dotted
  or indexed path (`"i.missing"`), while malformed paths, non-struct types
  and incomplete/unknown struct types still raise.
- `ffi/03_layout`, `ffi/117_offsetof_bitfields` and
  `ffi/179_runtime_offsetof_path` were updated from error assertions to the
  nil result, and the `cdef_layout` differential case now compares the absent
  field with LuaJIT (**36/36**) — with both the local dev LuaJIT and the
  Ubuntu 2.1 release used by CI.
- `doc/ffi.md` documents the nil result.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **239 core/JIT test files**, **465 FFI test files**, the
LuaJIT guard 36/36, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.280.0`.

## Known limitations

- `ffi.cast("int", nil)` and `ffi.gc` with a non-function finalizer keep
  Luar's defensive early errors; LuaJIT's corresponding behaviour is
  version-specific and undefined for the first case.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
- Packed aggregates with floating members are rejected by value; pass them
  by pointer.
