# Luar 0.281 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release makes
`jit.opt.start` validation strict.

## Highlights

- **`jit.opt.start` validates names and values.**  Unknown option names,
  missing `=`/values and malformed numbers now raise instead of being
  silently ignored; malformed booleans (`ir=2`, `table=2`) raise too.
- The LuaJIT option names Luar does not act on (`maxtrace`, `maxrecord`,
  `sizemcode`, the unroll/fold flags, ...) are accepted and recorded, so
  portable scripts keep working.  The Luar extensions `ir=0` and
  `hotloop=0` remain valid.
- New `jit_opt` differential case compares the acceptance matrix shared with
  LuaJIT (**37/37**, both the local dev LuaJIT and the Ubuntu 2.1 release);
  `tests/compat/jit_opt.lua` covers the accepted names, every error shape and
  resets the options for the rest of the suite.
- `doc/compatibility.md` documents the validation and the accepted no-ops.

## Verification

```sh
make test
make WITH_FFI=1 test
make WITH_FFI=1 test-fuzz
make WITH_FFI=1 test-asan
make release-check
make test-dist
```

Local results: **240 core/JIT test files**, **465 FFI test files**, the
LuaJIT guard 37/37, the stock-Lua guard 10/10, the 5000-case cdef fuzzer and
a clean ASan/UBSan pass.  The tarball reports `Luar 0.281.0`.

## Known limitations

- LuaJIT rejects `ir=0`; Luar accepts it as the documented J2 fallback.
- The no-op LuaJIT option values are recorded but not range-checked beyond
  being unsigned decimal integers.
- The direct call path is x86-64 only; other ABIs keep the libffi path.
- `jit.attach` still rejects `record`; `abort` does not carry function/PC.
