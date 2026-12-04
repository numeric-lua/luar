# Luar 0.298 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
`ffi.C`/`ffi.load` symbol behaviour coverage to the FFI suite.

## Highlights

- **`tests/ffi/478_ffi_c_symbols.lua`** pins the symbol lookup contract:
  repeated lookups of the same function return the same cdata (`rawequal`
  is true), identity survives interleaved lookups, eviction from the small
  fast cache and two collection cycles, and a function cdata keeps its
  `ffi.load` namespace (and therefore the `dlopen` handle) alive.
- The test covers `ffi.load("c")`, `ffi.load("c", true)` and `ffi.C`:
  different namespaces resolve the same exported address (`==` is true)
  while returning distinct cdata wrappers (`rawequal` is false), and each
  namespace keeps its own stable identity for repeated lookups.
- Missing symbols are exercised in both forms: an undeclared name fails
  with "missing declaration", a declared-but-absent function fails with
  "cannot resolve symbol", and after either failure the namespace and its
  cached function cdata remain usable.
- The new `c_symbols` differential case compares the same matrix with
  LuaJIT against both reference builds — the local development build and
  the Ubuntu 2.1 release — **53/53** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **482 FFI test files**, the
LuaJIT guard 53/53 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.298.0`.

## Known limitations

- The differential case uses symbols exported by libc on the Linux
  reference builds; platform-specific `dlsym` wording and macOS dyld lookup
  details are not compared.
- Error paths are compared by success/failure only, not by message text,
  because the loader's diagnostics differ between implementations.
- Cross-namespace identity is asserted as address equality plus distinct
  cdata wrappers; pointer values are never printed because they are address
  space dependent.
- Tests-only release; no runtime semantics changed.
