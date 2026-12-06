-- ffi/488_ffi_metatype_operators.lua -- arithmetic/comparison hooks.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local ct
local mt = {
  __add = function (a, b) return ct(a.x + b.x) end,
  __sub = function (a, b) return ct(a.x - b.x) end,
  __lt = function (a, b) return a.x < b.x end,
  __le = function (a, b) return a.x <= b.x end,
  __call = function (self, k) return self.x + k end,
}
ct = ffi.metatype("struct F488Item { int x; }", mt)

do H.eq((ct(2) + ct(3)).x, 5, "__add") end
do H.eq((ct(7) - ct(4)).x, 3, "__sub") end
do H.eq(ct(1) < ct(2), true, "__lt true") end
do H.eq(ct(2) < ct(2), false, "__lt false") end
do H.eq(ct(2) <= ct(2), true, "__le") end
do H.eq(ct(4)(6), 10, "__call") end

print("ffi/488_ffi_metatype_operators ok")
