-- ffi/541_ffi_load_paths.lua -- relative and absolute library paths.
local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")
local ffi = require "ffi"

S.helper()
ffi.cdef "int helper_sum8 (int, int, int, int, int, int, int, int);"

local rel = "tests/tmp/libluar_ffi_helper.so"
local dot = "./" .. rel
local abs = (os.getenv("PWD") or ".") .. "/" .. rel

do
  local lib = ffi.load(rel)
  H.eq(lib.helper_sum8(1, 1, 1, 1, 1, 1, 1, 1), 8, "relative path")
end

do
  local lib = ffi.load(dot)
  H.eq(lib.helper_sum8(2, 2, 2, 2, 2, 2, 2, 2), 16, "dot path")
end

do
  local lib = ffi.load(abs)
  H.eq(lib.helper_sum8(3, 3, 3, 3, 3, 3, 3, 3), 24, "absolute path")
end

do
  local a = ffi.load(rel)
  local b = ffi.load(dot)
  H.eq(a.helper_sum8(1, 2, 3, 4, 5, 6, 7, 8), 36, "first handle")
  H.eq(b.helper_sum8(1, 2, 3, 4, 5, 6, 7, 8), 36, "second handle")
end

do
  H.eq(ffi.load(abs).helper_sum8(0, 0, 0, 0, 0, 0, 0, 0), 0,
       "absolute repeat")
end

print("ffi/541_ffi_load_paths ok")
