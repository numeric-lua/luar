-- ffi/540_ffi_rtld_isolated.lua -- RTLD_LOCAL isolation in a fresh process.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")

S.helper()
local helper = "tests/tmp/libluar_ffi_helper.so"
local copy = "tests/tmp/libluar_ffi_helper_540.so"
local script = "tests/tmp/ffi_540_rtld.lua"
local out = "tests/tmp/ffi_540_rtld.out"

os.execute("cp " .. helper .. " " .. copy)

local f = assert(io.open(script, "w"))
f:write([[
local ffi = require "ffi"
local path = "]] .. copy .. [["
local lib = ffi.load(path, false)
ffi.cdef "int helper_sum4_540 (int, int, int, int);"
assert(lib.helper_sum4_540(1, 2, 3, 4) == 10)
local ok = pcall(function () return ffi.C.helper_sum4_540 end)
io.write(ok and "visible" or "local-only", " ")
ffi.load(path, true)
assert(ffi.C.helper_sum4_540(2, 2, 2, 2) == 8)
io.write("global\n")
]])
f:close()

local exe = arg[-1] or "./src/luar"
local ok = os.execute(exe .. " " .. script .. " > " .. out .. " 2>&1")
H.eq(ok, true, "subprocess exit")

local rf = assert(io.open(out, "r"))
local result = rf:read("a")
rf:close()

do H.eq(result:match("^(%S+)"), "local-only", "RTLD_LOCAL isolation") end
do H.eq(result:match("(%S+)\n$"), "global", "RTLD_GLOBAL promotion") end

do
  local rf2 = assert(io.open(out, "r"))
  H.check(#rf2:read("a") > 0, "subprocess output")
  rf2:close()
end

os.remove(script)
os.remove(out)
os.remove(copy)
H.eq(io.open(script, "r"), nil, "script removed")
H.eq(io.open(out, "r"), nil, "output removed")
H.eq(io.open(copy, "r"), nil, "copy removed")

print("ffi/540_ffi_rtld_isolated ok")
