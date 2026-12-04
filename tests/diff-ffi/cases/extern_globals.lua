-- diff-ffi/extern_globals.lua -- cdef extern data symbols, array globals
-- and ff.C data access.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function b (v) return v and "true" or "false" end

local helper_path = os.getenv("DIFF_FFI_HELPER")
if not helper_path then
  print("no-helper")
  return
end

ffi.cdef[[
int abs (int);
extern int diff_global_int;
extern double diff_global_double;
extern char diff_global_name[16];
extern int diff_global_values[4];
int diff_global_read_int (void);
void diff_global_set_int (int v);
int diff_global_read_value (int i);
int *diff_global_int_ptr (void);
int *diff_global_values_ptr (void);
extern int optind;
]]
local helper = ffi.load(helper_path)

-- Scalar data symbols: read, write from Lua, and cross-check from C.
print("read", n(helper.diff_global_int))
helper.diff_global_int = 7
print("write", n(helper.diff_global_int), n(helper.diff_global_read_int()))
helper.diff_global_set_int(19)
print("set", n(helper.diff_global_int), n(helper.diff_global_read_int()))
print("double", string.format("%.2f", tonumber(helper.diff_global_double)))
helper.diff_global_double = 1.25
print("double2", string.format("%.2f", tonumber(helper.diff_global_double)))

-- Character-array global: ffi.string and element writes.
print("name", ffi.string(helper.diff_global_name))
helper.diff_global_name[0] = string.byte("L")
print("name2", ffi.string(helper.diff_global_name))

-- Integer-array global: index reads and writes, sizeof and ctype.
print("values", n(helper.diff_global_values[0]), n(helper.diff_global_values[3]))
helper.diff_global_values[2] = 77
print("values2", n(helper.diff_global_read_value(2)))
print("array", n(ffi.sizeof(helper.diff_global_values)),
      b(ffi.istype("int[4]", helper.diff_global_values)))

-- The array cdata and the C pointer name the same storage.
print("identity", b(ffi.cast("void *", helper.diff_global_values) ==
                    ffi.cast("void *", helper.diff_global_values_ptr())))
print("scalar-ptr", b(ffi.cast("void *", helper.diff_global_int_ptr()) ~= nil))

-- A libc data symbol through ffi.C: optind is a plain int global.
print("ffi-C", b(ffi.C.optind >= 1), type(ffi.C.optind))
print("ffi-C-fn", n(ffi.C.abs(-4)))

-- Restore the helper's initial state for any later case in the same process.
helper.diff_global_int = 42
helper.diff_global_double = 2.5
ffi.copy(helper.diff_global_name, "luar")
helper.diff_global_values[0] = 10
helper.diff_global_values[1] = 20
helper.diff_global_values[2] = 30
helper.diff_global_values[3] = 40
print("restored", n(helper.diff_global_read_int()),
      ffi.string(helper.diff_global_name), n(helper.diff_global_read_value(3)))
