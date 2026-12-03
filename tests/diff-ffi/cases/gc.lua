-- diff-ffi/gc.lua -- ffi.gc finalizers.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

local finalized = 0
do
  local pointer = ffi.gc(ffi.new("int[1]"), function ()
    finalized = finalized + 1
  end)
  pointer[0] = 7
end
collectgarbage("collect")
collectgarbage("collect")
print(n(finalized))

local kept = ffi.gc(ffi.new("int[1]"), function ()
  finalized = finalized + 1
end)
print(n(finalized))
kept = nil
collectgarbage("collect")
collectgarbage("collect")
print(n(finalized))

local cleared = ffi.gc(ffi.new("int[1]"), function ()
  finalized = finalized + 1
end)
cleared = ffi.gc(cleared, nil)
cleared = nil
collectgarbage("collect")
collectgarbage("collect")
print(n(finalized))
