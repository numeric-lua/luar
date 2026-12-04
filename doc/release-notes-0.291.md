# Luar 0.291 release notes

Luar is a Lua 5.5.1 runtime with LuaJIT-style extensions.  This release adds
layout coverage for anonymous members, nested arrays, bitfields and flexible
array members to the FFI suite.

## Highlights

- **`tests/ffi/471_ffi_layout_anon.lua`** pins the layout of anonymous
  unions and structs inside a struct, nested arrays (`int[2][3]`), packed
  unsigned/signed/zero-width bitfields, and the `sizeof`/`offsetof` contract
  of a flexible array member.  The diff case compares every value with
  LuaJIT; the unit test also records that Luar exposes the flexible member
  as a zero-length array.
- The new `layout_anon` differential case compares the same layout matrix
  with LuaJIT against both reference builds — the local development build and
  the Ubuntu 2.1 release — **46/46** each.
- No runtime semantics changed.

## Verification

Local results: **240 core/JIT test files**, **475 FFI test files**, the
LuaJIT guard 46/46 (both reference builds), the stock-Lua guard 10/10, the
5000-case cdef fuzzer and `release-check`/`test-dist` clean.  The tarball
reports `Luar 0.291.0`.

## Known limitations

- A flexible array member is typed as a fixed zero-length array in Luar, so
  element access through it raises "array index out of bounds"; LuaJIT
  permits such access.  Only the portable `sizeof`/`offsetof` contract is
  asserted in the differential case.
- The differential case deliberately stays out of union type-punning and
  reads of uninitialized storage.
- Tests-only release; no runtime semantics changed.
