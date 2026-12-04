-- diff-ffi/errno_contract.lua -- ffi.errno previous-value contract, errno
-- preserved across a successful FFI call and a failed argument conversion,
-- and clearing with ffi.errno(0).
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

local helper_path = os.getenv("DIFF_FFI_HELPER")
if not helper_path then
  print("no-helper")
  return
end

ffi.cdef[[
int diff_errno_set (int err, int ret);
]]
local helper = ffi.load(helper_path)

-- Start from a known state; the previous value is not asserted here.
ffi.errno(0)

-- A successful C call sets errno and leaves it visible after the call.
print("call", n(helper.diff_errno_set(77, 42)))
print("after-call", n(ffi.errno()))

-- ffi.errno(new) returns the previous value and installs the new one.
local previous = ffi.errno(123)
print("previous", n(previous))
print("current", n(ffi.errno()))

-- A failed argument conversion must not clobber errno: 55 is installed by a
-- successful call, then the conversion error happens before the C function
-- runs.
print("preset", n(helper.diff_errno_set(55, 7)))
local ok = pcall(helper.diff_errno_set, 99, "not-an-int")
print("pcall", b(ok))
print("after-pcall", n(ffi.errno()))

-- Clearing returns the previous value and leaves errno at zero.
local cleared = ffi.errno(0)
print("cleared-previous", n(cleared))
print("cleared-current", n(ffi.errno()))
