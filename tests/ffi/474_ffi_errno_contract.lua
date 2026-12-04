-- tests/ffi/474_ffi_errno_contract.lua -- ffi.errno previous-value contract,
-- errno preserved across successful calls and a failed argument conversion,
-- and clearing with ffi.errno(0).
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require("ffi")

local lib = S.helper()

ffi.cdef[[
int helper_errno8 (int, int, int, int, int, int, int, int);
int helper_zero (void);
]]

-- Start from a known state.
ffi.errno(0)
H.eq(ffi.errno(), 0, "errno cleared")

-- A successful C call that sets errno keeps that value after the call.
H.eq(lib.helper_errno8(77, 0, 0, 0, 0, 0, 0, 0), 0, "errno helper return")
H.eq(ffi.errno(), 77, "errno set by the C call")

-- A later successful call that does not touch errno preserves it.
H.eq(lib.helper_zero(), 42, "helper_zero return")
H.eq(ffi.errno(), 77, "errno preserved across a successful call")

-- ffi.errno(new) returns the previous value and installs the new one.
local previous = ffi.errno(123)
H.eq(previous, 77, "ffi.errno(new) returns the previous value")
H.eq(ffi.errno(), 123, "ffi.errno(new) installs the new value")

-- A failed argument conversion must not clobber errno: 55 is installed by a
-- successful call, then the conversion error happens before the C function
-- runs.
H.eq(lib.helper_errno8(55, 0, 0, 0, 0, 0, 0, 0), 0, "errno preset return")
H.eq(ffi.errno(), 55, "errno preset by the C call")
local ok = pcall(lib.helper_errno8, 99, "not-an-int", 0, 0, 0, 0, 0, 0)
H.check(not ok, "argument conversion error propagated")
H.eq(ffi.errno(), 55, "errno preserved across a conversion-error pcall")

-- Clearing returns the previous value and leaves errno at zero.
previous = ffi.errno(0)
H.eq(previous, 55, "ffi.errno(0) returns the previous value")
H.eq(ffi.errno(), 0, "ffi.errno(0) clears errno")

print("ffi/474_ffi_errno_contract ok")
