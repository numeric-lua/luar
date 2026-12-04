-- tests/ffi/472_ffi_extern_globals.lua -- cdef extern data symbols, array
-- globals, ffi.C data access and write-back through C.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/472_ffi_extern_globals: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
local S = dofile("tests/ffi/support.lua")

ffi.cdef[[
int abs (int);
extern int test_global_int;
extern double test_global_double;
extern char test_global_name[16];
extern int test_global_values[4];
int test_global_read_int (void);
void test_global_set_int (int v);
int test_global_read_value (int i);
int *test_global_int_ptr (void);
int *test_global_values_ptr (void);
extern int optind;
]]
local h = S.helper()

-- A scalar extern variable is an lvalue: Lua writes are visible in C.
H.eq(tonumber(h.test_global_int), 42, "initial scalar global")
h.test_global_int = 7
H.eq(tonumber(h.test_global_int), 7, "scalar read after a Lua write")
H.eq(h.test_global_read_int(), 7, "C sees the Lua write")
h.test_global_set_int(19)
H.eq(tonumber(h.test_global_int), 19, "Lua sees the C write")
H.eq(h.test_global_read_int(), 19)

-- A double extern global keeps its type.
H.near(tonumber(h.test_global_double), 2.5, 1e-12, "initial double global")
h.test_global_double = 1.25
H.near(tonumber(h.test_global_double), 1.25, 1e-12, "double write")
H.near(tonumber(h.test_global_double), 1.25, 1e-12, "double read-back")

-- A character-array global supports ffi.string and element writes.
H.eq(ffi.string(h.test_global_name), "luar", "initial char-array global")
h.test_global_name[0] = string.byte("L")
H.eq(ffi.string(h.test_global_name), "Luar", "element write in a char array")
ffi.copy(h.test_global_name, "luar")
H.eq(ffi.string(h.test_global_name), "luar", "restored char array")

-- An integer-array global is a cdata array with a known size and ctype.
H.eq(tonumber(h.test_global_values[0]), 10, "array global first element")
H.eq(tonumber(h.test_global_values[3]), 40, "array global last element")
H.eq(ffi.sizeof(h.test_global_values), 16, "array global size")
H.check(ffi.istype("int[4]", h.test_global_values),
        "array global keeps its array ctype")
h.test_global_values[2] = 77
H.eq(h.test_global_read_value(2), 77, "C sees an array-global element write")

-- The array cdata and the C pointer alias the same storage.
H.check(ffi.cast("void *", h.test_global_values) ==
        ffi.cast("void *", h.test_global_values_ptr()),
        "array global and C pointer share an address")
H.check(ffi.cast("void *", h.test_global_int_ptr()) ~= nil,
        "a C helper can return the scalar global's address")

-- ffi.C resolves plain libc data symbols; optind is a scalar int global.
H.check(type(ffi.C.optind) == "number", "ffi.C optind is a number")
H.check(ffi.C.optind >= 1, "ffi.C optind is a valid option index")
local saved = ffi.C.optind
ffi.C.optind = 3
H.eq(ffi.C.optind, 3, "ffi.C data write")
ffi.C.optind = saved
H.eq(ffi.C.optind, saved, "ffi.C data write restored")
H.eq(ffi.C.abs(-4), 4, "ffi.C function calls still work")

-- Restore the helper's initial state for later tests in this process.
h.test_global_int = 42
h.test_global_double = 2.5
ffi.copy(h.test_global_name, "luar")
h.test_global_values[0] = 10
h.test_global_values[1] = 20
h.test_global_values[2] = 30
h.test_global_values[3] = 40
H.eq(h.test_global_read_int(), 42, "scalar global restored")
H.eq(ffi.string(h.test_global_name), "luar", "char array restored")
H.eq(h.test_global_read_value(3), 40, "array global restored")

print("ffi/472_ffi_extern_globals ok")
