# Luar 0.254 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release
caches the last numeric struct/union field lookup.

## Highlights

- **One-entry field cache per struct.**  The FFI read/write hooks keep the
  last direct, non-bitfield field name (interned `TString*` pointer),
  offset and type.  Repeated `s.x` access avoids the field-name scan;
  adding a field invalidates the cache.  Nested/anonymous fields and
  alternating names are not cached, so correctness is unchanged.
- **Measured effect.**  A two-field interpreted 1M-iteration loop drops
  from 60.0/63.2 ms to 51.0/53.3 ms for read/write (~15%), on top of the
  existing field fast path.
- **Scope.**  Only the direct non-bitfield get/set hooks use the cache;
  bitfields, 8-byte and aggregate fields, missing members, metatypes and
  non-cdata userdata keep the regular path.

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
The release tarball reports `Luar 0.254.0`.

## Known limitations

- The cache is one entry per struct; alternating field names re-scan.
  Nested/anonymous fields are deliberately not cached.
- The measured gain is ~15% on the field loop; the dominant cost is still
  the VM hook and the TValue write, not the scan.
- Generic TFOR/J4 call tracing remains the next major product gap
  (`doc/jit-design.md` §13.1); this release is an additive field win.
