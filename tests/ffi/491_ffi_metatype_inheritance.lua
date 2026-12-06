-- ffi/491_ffi_metatype_inheritance.lua -- method lookup through a metatype
-- __index chain.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

local base = { base = function (self) return "base" end }
local derived = setmetatable(
  { derived = function (self) return "derived" end },
  { __index = base })

local Base = ffi.metatype("struct F491Base { int x; }", {__index = base})
local Derived = ffi.metatype("struct F491Derived { int x; int y; }",
                             {__index = derived})

do
  local b = Base()
  H.eq(b:base(), "base", "base method")
end

do
  local d = Derived()
  H.eq(d:derived(), "derived", "derived method")
  H.eq(d:base(), "base", "inherited method")
end

do
  local d = Derived()
  H.eq(d.base(d), "base", "inherited method with explicit self")
end

do
  local b = Base()
  H.eq(b.derived, nil, "base does not inherit derived")
end

do
  local d = Derived()
  H.eq(d.x, 0, "derived field x")
  H.eq(d.y, 0, "derived field y")
end

print("ffi/491_ffi_metatype_inheritance ok")
