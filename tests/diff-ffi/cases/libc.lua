-- diff-ffi/libc.lua -- calls through ffi.C.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

print(n(ffi.C.strlen("hello")))
print(n(ffi.C.abs(-7)))
print(ffi.string(ffi.C.strchr("hello", string.byte("l"))))
print(n(ffi.C.atoi("123")))
print(n(ffi.C.toupper(string.byte("a"))))
