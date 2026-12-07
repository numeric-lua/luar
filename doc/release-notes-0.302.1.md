# Luar 0.302.1 release notes

This is a compatibility-pin fix for 0.302.0.  There is no runtime change.

## Fix

- Update `tests/compat/milestone_300.lua` to expect
  `luar.version_num == 30201` and `luar.version == "0.302.1"`.  The 0.302.0
  tag shipped with the old numeric pin, so the compatibility suite failed
  despite correct runtime behaviour.
- The 0.302.0 release remains available; use 0.302.1 for a tag whose full
  compatibility/CI matrix is green.

The J4 float `FORLOOP`, float/two-op upvalue inlining, Lua-closure
TFORCSTEP roots and JIT hook fast path from 0.302.0 are unchanged.

## Verification

Local: `make test` and `make WITH_FFI=1 test` pass (249 core/JIT, 528 FFI),
release-check and test-dist clean; CI is the tag workflow.  The tarball
reports `Luar 0.302.1`.
