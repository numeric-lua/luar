-- consumer/luatorch.lua -- real-world consumer from the numeric-lua stack.
--
-- Loads the full luatorch 0.34 Lua layer (tensor API, nn, libtorch-backed
-- kernels) on top of the Luar FFI, then checks the same C ABI directly.
-- luatorch targets LuaJIT, so the test supplies two small compatibility
-- shims *in the test*, not in the runtime:
--
--   * a two-function `bit` module (Luar intentionally has no `bit`
--     library; native 5.5 operators do the work), and
--   * a `require` wrapper that returns one value, because luatorch's table
--     constructors rely on LuaJIT's single-return `require`.  Lua 5.5
--     expands the last call into the module and its loader data.
--
-- Skipped when the sibling luatorch checkout or its shared library is not
-- built, so the suite stays self-contained.

local H = dofile("tests/helpers.lua")

local okffi, ffi = pcall(require, "ffi")
if not okffi then
  print("consumer/luatorch: skipped (FFI not built)")
  return
end

local function exists (path)
  local f = io.open(path, "rb")
  if f then f:close(); return true end
  return false
end

local root = os.getenv("LUATORCH_LUA")
if not root or root == "" then
  for _, p in ipairs({
    "../luatorch/lua",
    "../../luatorch/lua",
    "/home/machine/Códigos/numeric-lua/luatorch/lua",
  }) do
    if exists(p .. "/torch/init.lua") then root = p; break end
  end
end
if not root then
  print("consumer/luatorch: skipped (luatorch/lua not found)")
  return
end

local so = os.getenv("LUATORCH_SO")
if not so or so == "" then
  for _, p in ipairs({
    root .. "/../build/libluatorch.so",
    "../luatorch/build/libluatorch.so",
    "../../luatorch/build/libluatorch.so",
    "/home/machine/Códigos/numeric-lua/luatorch/build/libluatorch.so",
  }) do
    if exists(p) then so = p; break end
  end
end
if not so then
  print("consumer/luatorch: skipped (libluatorch.so not built)")
  return
end

local saved_require = require
local saved_path = package.path
local saved_bit = package.preload["bit"]

local function restore ()
  require = saved_require
  package.path = saved_path
  if saved_bit == nil then
    package.preload["bit"] = nil
  else
    package.preload["bit"] = saved_bit
  end
end

local loaded, torch, nn = pcall(function ()
  package.path = root .. "/?.lua;" .. root .. "/?/init.lua;" .. package.path
  if package.preload["bit"] == nil then
    package.preload["bit"] = function ()
      local function tobit (x)
        x = x & 0xffffffff
        if x >= 0x80000000 then x = x - 0x100000000 end
        return x
      end
      return {
        tobit = tobit,
        bxor = function (a, b) return tobit(a) ~ tobit(b) end,
        band = function (a, b) return tobit(a) & tobit(b) end,
        bor = function (a, b) return tobit(a) | tobit(b) end,
        bnot = function (a) return tobit(~a) end,
        lshift = function (a, n) return tobit(a) << (n & 31) end,
        rshift = function (a, n)
          return tobit((tobit(a) & 0xffffffff) >> (n & 31))
        end,
      }
    end
  end
  require = function (name) return (saved_require(name)) end
  local t = require("torch")
  local n = require("torch.nn")
  return t, n
end)
restore()

if not loaded then
  print("consumer/luatorch: skipped (" .. tostring(torch) .. ")")
  return
end

-- The layer already declared the lt_tensor ABI through ffi.cdef; use the
-- same library handle for the direct calls instead of declaring it twice.
local lib = require("torch.lib").lib
H.check(lib ~= nil, "torch.lib handle")

local sizes = ffi.new("int64_t[2]", {2, 3})
local a = lib.lt_zeros(2, sizes, 1)
local b = lib.lt_zeros(2, sizes, 1)
H.check(a ~= nil and b ~= nil, ffi.string(lib.lt_last_error()))
H.eq(lib.lt_dim(a), 2)
H.eq(lib.lt_numel(a), 6)

local c = lib.lt_add(a, b, 0)
H.check(c ~= nil, ffi.string(lib.lt_last_error()))
local idx = ffi.new("int64_t[2]", {1, 2})
local out = ffi.new("double[1]")
H.eq(lib.lt_item_f64(c, 2, idx, out), 0)
H.eq(out[0], 0.0)

local data = ffi.new("double[4]", {1.5, 2.5, 3.5, 4.5})
local one = ffi.new("int64_t[1]", {4})
local t = lib.lt_from_data(data, 1, one, 1)
H.check(t ~= nil, ffi.string(lib.lt_last_error()))
local i0 = ffi.new("int64_t[1]", {3})
H.eq(lib.lt_item_f64(t, 1, i0, out), 0)
H.eq(out[0], 4.5)

H.check(#ffi.string(lib.lt_version()) > 0, "lt_version")
lib.lt_free(a); lib.lt_free(b); lib.lt_free(c); lib.lt_free(t)

-- High-level layer: creation, elementwise, matmul and a nn module.
H.check(type(torch.randn) == "function", "torch.randn missing")
H.check(type(nn.Linear) == "table", "torch.nn.Linear missing")

local x = torch.ones(8, 8)
local y = torch.ones(8, 8)
H.eq((x + y):sum():item(), 128, "tensor add/sum")
H.eq(x:mm(y):sum():item(), 512, "tensor matmul/sum")

-- Bulk Luar helpers over the tensor's float32 storage.
local xp = ffi.cast("float *", lib.lt_data_ptr(x:contiguous().h))
local flat = ffi.array_totable(xp, 64)
H.eq(#flat, 64, "array_totable length")
local flat_sum = 0
for i = 1, #flat do flat_sum = flat_sum + flat[i] end
H.eq(flat_sum, 64, "array_totable sum")
local iter_sum = 0
for _, v in ffi.array_iter(xp, 64) do iter_sum = iter_sum + v end
H.eq(iter_sum, 64, "array_iter sum")
local values_sum = 0
for v in ffi.array_values(xp, 64) do values_sum = values_sum + v end
H.eq(values_sum, 64, "array_values sum")

-- The same value-only iterator across the scalar tensor dtypes.  The
-- pointer cast follows dtype_id: 0 float, 1 double, 2 int64, 3 int32.
local function fast_values (tensor)
  local c = tensor:contiguous()
  local n = c:numel()
  local p = lib.lt_data_ptr(c.h)
  local dtype = c:dtype_id()
  if dtype == 0 then return ffi.array_values(ffi.cast("float *", p), n) end
  if dtype == 1 then return ffi.array_values(ffi.cast("double *", p), n) end
  if dtype == 2 then return ffi.array_numbers(ffi.cast("int64_t *", p), n) end
  if dtype == 3 then return ffi.array_values(ffi.cast("int32_t *", p), n) end
  if dtype == 4 then return ffi.array_values(ffi.cast("int16_t *", p), n) end
  if dtype == 5 then return ffi.array_values(ffi.cast("int8_t *", p), n) end
  if dtype == 6 then return ffi.array_values(ffi.cast("uint8_t *", p), n) end
  if dtype == 7 then return ffi.array_values(ffi.cast("_Bool *", p), n) end
  return nil
end
local function fast_sum (tensor)
  local s = 0
  for v in fast_values(tensor) do
    if type(v) == "boolean" then
      if v then s = s + 1 end
    else
      s = s + tonumber(v)
    end
  end
  return s
end

H.eq(fast_sum(x), 64, "fast_values float32")
local xd = torch.DoubleTensor(4):fill_(2.5)
H.eq(fast_sum(xd), 10, "fast_values double")
local xi = torch.IntTensor(4):fill_(3)
H.eq(fast_sum(xi), 12, "fast_values int32")
local xl = torch.LongTensor(4):fill_(4)
H.eq(fast_sum(xl), 16, "fast_values int64")
local xs = torch.ShortTensor(4):fill_(2)
H.eq(fast_sum(xs), 8, "fast_values int16")
local xc = torch.CharTensor(4):fill_(-2)
H.eq(fast_sum(xc), -8, "fast_values int8")
local xb = torch.ByteTensor(4):fill_(250)
H.eq(fast_sum(xb), 1000, "fast_values uint8")
local xbool = torch.BoolTensor(4):fill_(1)
H.eq(fast_sum(xbool), 4, "fast_values bool")

local model = nn.Linear(4, 3)
H.check(model ~= nil, "Linear constructor")
H.eq(model.weight:dim(), 2, "Linear weight rank")

print("consumer/luatorch ok (" .. tostring(torch.VERSION) .. ")")
