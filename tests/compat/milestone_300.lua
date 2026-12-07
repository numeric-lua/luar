-- tests/compat/milestone_300.lua -- torch-free smoke of the 0.300 surface:
-- the version identity, the require("jit")/require("jit.util") modules,
-- the table.new/table.clear require modules and the FFI availability
-- guard.  Runs with and without WITH_FFI=1.
-- The version pins track the current release (see doc/release-process.md).
local H = dofile("tests/helpers.lua")

H.eq(luar.version, "0.312.0", "luar.version")
H.eq(luar.version_num, 31200, "luar.version_num")
H.eq(luar.lua_version, "Lua 5.5.1", "Lua base version")
H.eq(type(luar.features), "table", "feature matrix")
H.eq(luar.features.table, true, "table extensions are always built")
H.eq(type(luar.features.jit), "boolean", "jit feature flag is a boolean")
H.eq(type(luar.features.ffi), "boolean", "ffi feature flag is a boolean")

-- require("jit") and require("jit.util") are modules, not just fields.
local jit = require("jit")
H.eq(type(jit), "table", "require(jit)")
H.eq(require("jit"), jit, "require(jit) is cached")
H.eq(jit.version, "Luar 0.312.0", "jit.version")
local jit_api = {"status", "on", "off", "flush", "dump", "attach",
                 "trace", "traces", "ir", "stats"}
for i = 1, #jit_api do
  H.eq(type(jit[jit_api[i]]), "function", "jit." .. jit_api[i])
end
H.eq(type(jit.opt), "table", "jit.opt table")
H.eq(type(jit.opt.start), "function", "jit.opt.start")
H.eq(type(jit.status()), "boolean", "jit.status returns a boolean")
H.eq(type(jit.util), "table", "jit.util table")

local u = require("jit.util")
H.eq(type(u), "table", "require(jit.util)")
local util_api = {"traceinfo", "funcinfo", "funcbc", "funcuvname"}
for i = 1, #util_api do
  H.eq(type(u[util_api[i]]), "function", "jit.util." .. util_api[i])
end

-- table.new/table.clear are modules as well as table fields.
local new = require("table.new")
local clear = require("table.clear")
H.eq(type(new), "function", "require(table.new)")
H.eq(type(clear), "function", "require(table.clear)")
H.eq(new, table.new, "table.new module is the table field")
H.eq(clear, table.clear, "table.clear module is the table field")
local t = new(4, 4)
t[1], t.key = 1, "value"
clear(t)
H.eq(next(t), nil, "table.clear empties the table")

-- FFI is optional: the runtime and this test work without it, and the
-- feature flag must agree with require.
local ffi_ok, ffi = pcall(require, "ffi")
H.eq(luar.features.ffi, ffi_ok, "luar.features.ffi agrees with require")
if ffi_ok then
  H.eq(type(ffi), "table", "ffi module")
  H.eq(type(ffi.cdef), "function", "ffi.cdef")
  H.eq(type(ffi.new), "function", "ffi.new")
  H.eq(type(ffi.sizeof), "function", "ffi.sizeof")
  H.eq(type(ffi.load), "function", "ffi.load")
  H.eq(type(ffi.C), "userdata", "ffi.C namespace")
else
  H.eq(package.loaded.ffi, nil, "failed require leaves no ffi module cached")
end

print("compat/milestone_300 ok")
