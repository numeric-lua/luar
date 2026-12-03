-- diff-ffi/errno.lua -- ffi.errno and a failing libc call.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end

ffi.cdef[[
void *fopen (const char *path, const char *mode);
int fclose (void *stream);
]]
print(n(ffi.errno()))
ffi.errno(123)
print(n(ffi.errno()))
ffi.errno(0)

local missing = ffi.C.fopen("/definitely/not/a/real/path", "r")
print(missing == nil and "null" or "open")
print(n(ffi.errno()))
ffi.errno(0)
print(n(ffi.errno()))
