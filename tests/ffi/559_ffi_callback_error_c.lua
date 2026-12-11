-- ffi/559_ffi_callback_error_c.lua -- callback errors raised inside libc.
local H = dofile("tests/helpers.lua")
local ffi = require "ffi"

ffi.cdef[[
void qsort (void *, size_t, size_t, int (*)(const void *, const void *));
]]

local data = ffi.new("int[2]", {2, 1})
local bad = ffi.cast("int (*)(const void *, const void *)",
                     function () error("qerr559") end)

ffi.callback_error()

do
  H.eq(pcall(ffi.C.qsort, data, 2, ffi.sizeof("int"), bad), true,
       "qsort survives callback error")
end

do
  H.eq(data[0], 2, "first element retained")
  H.eq(data[1], 1, "second element retained")
end

do
  local err = ffi.callback_error()
  H.check(type(err) == "string", "error reported")
  H.check(err:find("qerr559", 1, true) ~= nil, "error message")
end

do
  H.eq(ffi.callback_error(), nil, "error consumed")
end

do
  local good = ffi.cast("int (*)(const void *, const void *)",
                        function (a, b)
                          local x = ffi.cast("const int *", a)[0]
                          local y = ffi.cast("const int *", b)[0]
                          return x < y and -1 or (x > y and 1 or 0)
                        end)
  ffi.C.qsort(data, 2, ffi.sizeof("int"), good)
  H.eq(data[0], 1, "valid comparator first")
  H.eq(data[1], 2, "valid comparator second")
end

print("ffi/559_ffi_callback_error_c ok")
