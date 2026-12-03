-- diff-ffi/platform.lua -- ffi.os/ffi.arch and the abi flags.
local ffi = require("ffi")
local function b (v) return v and "true" or "false" end

print(ffi.os)
print(ffi.arch)
local names = { "32bit", "64bit", "le", "be", "fpu", "softfp", "hardfp",
                "eabi", "win", "gc64" }
for _, name in ipairs(names) do
  print(name .. "=" .. b(ffi.abi(name)))
end
