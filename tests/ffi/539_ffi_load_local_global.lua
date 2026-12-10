-- ffi/539_ffi_load_local_global.lua -- RTLD_LOCAL vs RTLD_GLOBAL.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
local path = "tests/tmp/libluar_ffi_helper_539.so"
os.execute("cp tests/tmp/libluar_ffi_helper.so " .. path)

local local_lib = ffi.load(path, false)
ffi.cdef "int helper_sum4_539 (int, int, int, int);"

do
  H.eq(local_lib.helper_sum4_539(1, 2, 3, 4), 10, "local namespace symbol")
end

do
  local lib = ffi.load(path, true)
  H.eq(lib.helper_sum4_539(2, 2, 2, 2), 8, "global namespace symbol")
end

do
  H.eq(ffi.C.helper_sum4_539(3, 3, 3, 3), 12, "global symbol in ffi.C")
end

do
  local ok = pcall(function () return ffi.C.helper_sum4_539 end)
  H.eq(ok, true, "global symbol remains after namespace drop")
end

os.remove(path)
H.eq(io.open(path, "r"), nil, "temporary copy removed")

print("ffi/539_ffi_load_local_global ok")
