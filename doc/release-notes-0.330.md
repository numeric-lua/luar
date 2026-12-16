# Luar 0.330 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
hardens FFI callbacks: coroutine-correct C-invoked Lua calls, narrowed
packed scalar returns, freed-callback safety, and broad FFI/`jit`
regression coverage.

## Highlights

- **Callback coroutines.**  C-invoked Lua callbacks now run on the Lua
  thread that made the C call (preserving coroutine context) instead of
  always returning to the state that created the callback.
- **Packed scalar returns.**  Direct packed-callback scalar returns are
  narrowed to the declared C width/signedness, including `_Bool`
  normalization and 4-byte float rounding, instead of leaking the full
  Lua integer/`double` value.
- **Freed callbacks.**  `cb:free()` now retires a callback instead of
  releasing its closure immediately: Lua use reports `already freed`,
  while C code that retained the function pointer gets a zero-returning
  tombstone until GC.  Calling a freed callback (scalar or packed) and
  freeing a callback from inside its own invocation now report clear
  errors instead of dereferencing cleared metadata.
- **Packed argument shapes.**  Packed-argument callbacks with scalar
  returns can be called directly from Lua; the Lua receiver is invoked
  with the arguments unchanged.  Packed-return shapes with one scalar and
  more than one packed argument are rejected instead of silently
  returning a zeroed aggregate.
- **Documentation.**  `doc/ffi.md` now describes aggregate callback
  returns accurately.
- **Coverage.**  The accumulated test batch adds FFI callback, errno,
  vararg, ctype identity, `ffi.load` and `jit.*` control-surface cases.

## Verification

Local results: 293 test files, 0 failures, and the differential suite
reports 10 cases identical to stock Lua.  `tools/release-check.sh` passes
all 30 checks.

## Known limitations

- The direct-call path covers scalar-return callbacks with packed
  arguments only; aggregate return shapes still take the libffi trampoline
  or are rejected.
- Linux x86-64 remains the fully verified target; macOS ARM64 is optional
  and has no JIT tier.
