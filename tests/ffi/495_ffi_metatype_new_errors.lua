-- ffi/495_ffi_metatype_new_errors.lua -- __new errors and unusual returns.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

do
  local ct = ffi.metatype("struct F495Err { int x; }",
                          {__new = function () error("boom495") end})
  H.raises(function () ct() end, "boom495")
  local ok = pcall(ct)
  H.eq(ok, false, "error repeated")
end

do
  local ct = ffi.metatype("struct F495Nil { int x; }",
                          {__new = function () return nil end})
  H.eq(ct(), nil, "__new nil return")
end

do
  local ct = ffi.metatype("struct F495Num { int x; }",
                          {__new = function () return 5 end})
  H.eq(ct(), 5, "__new number return")
end

do
  local ct = ffi.metatype("struct F495Ok { int x; }",
                          {__new = function (t) local v = ffi.new(t); v.x = 8; return v end})
  local v = ct()
  H.eq(v.x, 8, "constructor after errors")
end

do
  local ct = ffi.metatype("struct F495Str { int x; }",
                          {__new = function () return "value" end})
  H.eq(ct(), "value", "__new string return")
end

print("ffi/495_ffi_metatype_new_errors ok")
