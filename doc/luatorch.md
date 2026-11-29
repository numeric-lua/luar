# Adopting Luar's bulk iterators in luatorch

`luatorch` 0.34 iterates tensors through a Lua closure (`next_value` →
`reader` → `canonical_double`).  On Luar that path costs ~140 ns/element.
Luar's additive `ffi.array_values`/`ffi.array_totable` helpers can replace
it for the scalar dtypes, without changing the tensor API.

A ready-to-apply copy is `contrib/luatorch-bulk.patch` (run
`git -C luatorch apply ../luar/contrib/luatorch-bulk.patch`; the patch was
checked with `git apply --check` against luatorch 0.34).  It was also
applied on the real checkout at `luatorch` main `e8c3af4`, branch
`luar-bulk-adoption` (commit `1221238`, pushed to
<https://github.com/numeric-lua/luatorch/tree/luar-bulk-adoption>), with
Luar 0.260.1: the semantic
checks passed and the measured int64 path was `iter` 11.7 ms and
`totable` 7.2 ms on 1M elements (12.2 -> 2.6 ms for `iter` with
`jit.opt.start("ir=1")`, ~4.7x).  The full luatorch benchmark was not run
there because its runner needs the LuaJIT `bit` shim.

This is a **consumer-side** patch; the Luar runtime does not modify
luatorch.  The numbers below were measured on a scratch copy of
`luatorch/lua` (only the Lua tree was copied; the existing
`build/libluatorch.so` was used), with `torch.randn(1000000)`.

## Patch

In `lua/torch/tensor.lua`, `Tensor:iter` can return a bulk iterator when
the dtype is float32 (0), float64 (1), int64 (2), int32 (3), int16 (4),
int8 (5), uint8 (6) or bool (7):

```lua
function Tensor:iter()
  local contiguous = self:contiguous()
  local count = contiguous:numel()
  local pointer = lib.lt_data_ptr(contiguous.h)
  if pointer == nil then error(last_error(), 3) end
  local dtype = contiguous:dtype_id()
  local values
  if dtype == 0 then
    values = ffi.array_values(ffi.cast("float *", pointer), count)
  elseif dtype == 1 then
    values = ffi.array_values(ffi.cast("double *", pointer), count)
  elseif dtype == 3 then
    values = ffi.array_values(ffi.cast("int32_t *", pointer), count)
  elseif dtype == 4 then
    values = ffi.array_values(ffi.cast("int16_t *", pointer), count)
  elseif dtype == 5 then
    values = ffi.array_values(ffi.cast("int8_t *", pointer), count)
  elseif dtype == 6 then
    values = ffi.array_values(ffi.cast("uint8_t *", pointer), count)
  elseif dtype == 7 then
    values = ffi.array_values(ffi.cast("_Bool *", pointer), count)
  elseif dtype == 2 then
    values = ffi.array_numbers(ffi.cast("int64_t *", pointer), count)
  end
  if values ~= nil then
    -- the tensor is the generic-for state, keeping its storage alive
    return values, contiguous, nil
  end
  -- existing reader/next_value fallback (int64, int16, uint8, bool, ...)
end
```

`Tensor:totable` can use the flat materializer and return it directly for
a 1-D tensor:

```lua
  local dtype = contiguous:dtype_id()
  local values
  if dtype == 0 then
    values = ffi.array_totable(ffi.cast("float *", pointer), count)
  elseif dtype == 1 then
    values = ffi.array_totable(ffi.cast("double *", pointer), count)
  elseif dtype == 3 then
    values = ffi.array_totable(ffi.cast("int32_t *", pointer), count)
  elseif dtype == 4 then
    values = ffi.array_totable(ffi.cast("int16_t *", pointer), count)
  elseif dtype == 5 then
    values = ffi.array_totable(ffi.cast("int8_t *", pointer), count)
  elseif dtype == 6 then
    values = ffi.array_totable(ffi.cast("uint8_t *", pointer), count)
  elseif dtype == 7 then
    values = ffi.array_totable(ffi.cast("_Bool *", pointer), count)
  elseif dtype == 2 then
    values = ffi.array_number_table(ffi.cast("int64_t *", pointer), count)
  else
    values = {}
    local reader = make_reader(dtype, pointer)
    for i = 1, count do values[i] = reader(i - 1) end
  end
  local sizes = contiguous:sizes()
  if #sizes == 1 then return values end
  -- existing nested build for 2-D and above
```

## Measured effect

Scratch copy, 1M float32, best of five, three runs:

| Operation | luatorch 0.34 | patched | speedup |
| --- | ---: | ---: | ---: |
| `tensor:iter()` sum (float32) | 139.0–145.3 ms | **10.5–10.7 ms** | ~13x |
| `tensor:totable()` (float32, 1D) | 138.3–148.7 ms | **9.4–10.2 ms** | ~14x |
| `tensor:totable()` (float32, 1000×1000) | 138.2 ms | **31.4 ms** | ~4.4x |
| `tensor:iter()` sum (int64) | 577.8 ms | **10.0 ms** | ~58x |
| int64 `iter` with `ir=1` (real branch) | 12.2 ms | **2.6 ms** | ~4.7x |
| `tensor:totable()` (int64) | 509.4 ms | **9.8 ms** | ~52x |

The 1-D `totable` returns the flat materialised table directly; 2-D and
above still build nested tables from it, which is why the 2-D gain is
smaller (4.4x).

The patched values are raw Lua numbers.  The original `reader` calls
`canonical_double`, which maps cdata/nil and non-canonical NaN payloads to
`0/0`; the bulk path leaves a NaN payload as produced by the C kernel.  If
canonical NaN bits matter, wrap only NaNs (`if v ~= v then v = 0/0 end`) and
accept the extra branch.

## Caveats

- All scalar dtypes (0–7) take the bulk path: float/double/int32/int16/
  int8/uint8 use `array_values`/`array_totable`, int64 uses
  `array_numbers` for `iter` and `array_number_table` for `totable`, and
  bool uses `array_values`/`array_totable`.
  Non-scalar dtypes keep the existing reader.
- The small dtypes were validated in the scratch copy and in
  `tests/consumer/luatorch.lua`; only float32/int64 have timing rows.
- The iterator must keep the tensor as its generic-for state; do not return
  only the closure if the caller may drop the tensor.
- Direct indexing in a J2-compiled loop is still faster than a bulk
  iterator (~1.7 ns vs ~9 ns per element); the bulk helpers target the
  generic-for and `totable` patterns that cannot be traced.
- This patch is not part of luatorch upstream; it is an adoption example
  validated against the real Lua layer and C library.
