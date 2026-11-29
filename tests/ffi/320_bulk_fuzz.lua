-- ffi/320_bulk_fuzz.lua -- deterministic randomized checks for the bulk
-- iterators, materializer and their TFORCALL fast path.
local H = dofile("tests/helpers.lua")
local ffi = require("ffi")

math.randomseed(0x5eed1234)
local was_on = jit.status()

local function expected_value (kind, i)
  if kind == "int32" then return i * 37 % 101 - 50 end
  if kind == "uint32" then return i * 37 % 101 end
  if kind == "double" then return (i * 0.25) - 3.5 end
  if kind == "float" then return (i % 17) - 8.0 end
  if kind == "bool" then return (i % 3) == 0 end
  return i - 64  -- int64
end

local types = {
  {"int32", "int32_t", "int32_t *"},
  {"uint32", "uint32_t", "uint32_t *"},
  {"double", "double", "double *"},
  {"float", "float", "float *"},
  {"bool", "_Bool", "_Bool *"},
  {"int64", "int64_t", "int64_t *"},
}

for trial = 1, 120 do
  local spec = types[(trial - 1) % #types + 1]
  local kind, ctype, ptype = spec[1], spec[2], spec[3]
  local n = math.random(0, 96)
  local a = ffi.new(ctype .. "[?]", n)
  for i = 0, n - 1 do a[i] = expected_value(kind, i) end

  -- Alternate the interpreter and the JIT (the TFORCALL hook is used by
  -- both; the JIT keeps the surrounding test honest).
  if trial % 2 == 0 then jit.on() else jit.off() end

  local table_all = ffi.array_totable(a)
  H.eq(#table_all, n, "totable length " .. kind)
  for i = 1, n do
    local got = table_all[i]
    if type(got) ~= "boolean" then got = tonumber(got) end
    H.eq(got, expected_value(kind, i - 1), "totable value " .. kind)
  end

  local prefix = math.random(0, n)
  H.eq(#ffi.array_totable(a, prefix), prefix, "totable prefix " .. kind)
  local p = ffi.cast(ptype, a)
  H.eq(#ffi.array_totable(p, n), n, "totable pointer " .. kind)

  local values_sum = 0
  local values_count = 0
  for v in ffi.array_values(a) do
    values_count = values_count + 1
    if kind == "bool" then
      if v then values_sum = values_sum + 1 end
    else
      values_sum = values_sum + tonumber(v)
    end
  end
  local expect = 0
  for i = 0, n - 1 do
    local v = expected_value(kind, i)
    if kind == "bool" then if v then expect = expect + 1 end
    else expect = expect + v end
  end
  H.eq(values_count, n, "values count " .. kind)
  H.eq(values_sum, expect, "values sum " .. kind)

  local iter_sum, iter_count = 0, 0
  for i, v in ffi.array_iter(a) do
    iter_count = iter_count + 1
    H.eq(i, iter_count, "iter index " .. kind)
    if kind == "bool" then
      if v then iter_sum = iter_sum + 1 end
    else
      iter_sum = iter_sum + tonumber(v)
    end
  end
  H.eq(iter_count, n, "iter count " .. kind)
  H.eq(iter_sum, expect, "iter sum " .. kind)

  -- array_numbers yields the same values as Lua numbers for numeric kinds.
  if kind ~= "bool" then
    local nsum, ncount = 0, 0
    for v in ffi.array_numbers(a) do
      ncount = ncount + 1
      nsum = nsum + tonumber(v)
    end
    H.eq(ncount, n, "numbers count " .. kind)
    H.eq(nsum, expect, "numbers sum " .. kind)
    local nt = ffi.array_number_table(a)
    H.eq(#nt, n, "number_table length " .. kind)
    local tsum = 0
    for i = 1, n do tsum = tsum + nt[i] end
    H.eq(tsum, expect, "number_table sum " .. kind)
  end

  -- Force the J4 TFOR root for the scalar numeric kinds.  Signed int64
  -- array_numbers is inlined; int64 array_values stays a cdata fallback.
  if kind ~= "bool" and n > 0 then
    jit.opt.start("ir=1", "hotloop=1", "hotexit=1")
    jit.on()
    local ir_sum = 0
    for v in ffi.array_numbers(a) do ir_sum = ir_sum + tonumber(v) end
    H.eq(ir_sum, expect, "J4 numbers sum " .. kind)
    local ir_vsum = 0
    for v in ffi.array_values(a) do ir_vsum = ir_vsum + tonumber(v) end
    H.eq(ir_vsum, expect, "J4 values sum " .. kind)
    jit.opt.start("ir=0", "hotloop=56")
    if was_on then jit.on() else jit.off() end
  end

  -- Counts and the value-only prefix use the same range.
  local vp_count = 0
  for _ in ffi.array_values(a, prefix) do vp_count = vp_count + 1 end
  H.eq(vp_count, prefix, "values prefix " .. kind)
  local ip_count = 0
  for _ in ffi.array_iter(a, prefix) do ip_count = ip_count + 1 end
  H.eq(ip_count, prefix, "iter prefix " .. kind)

  -- Force a collection between elements; the source must stay alive.
  local kept = ffi.array_values(a)
  for _ in kept do collectgarbage("step") end
end

if was_on then jit.on() else jit.off() end
print("ffi/320_bulk_fuzz ok")
