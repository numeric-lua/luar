# Changelog

All notable changes to Luar are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/); versions follow semver for
the runtime, while the Lua language surface follows upstream Lua.

## Unreleased

### Added

- Mixed packed callbacks now support a packed struct return with one scalar
  plus up to three packed arguments; the mixed return thunk also passes all
  declared arguments to the Lua receiver instead of a hardcoded two.

- Mixed packed callbacks (one scalar plus packed arguments) now accept
  pointer and function-pointer scalar arguments, passing them as cdata on C
  invocations.

- `ffi.callback` now supports zero-argument callbacks returning a non-natural
  packed struct (for example `struct { char c; int i; } packed (void)`),
  using the packed sret thunk and returning aggregates by value.

### Fixed

- Fixed a stack buffer overflow in the mixed packed callback thunk
  generator when returning 16-byte packed structs (the emitted code could
  exceed the previous 192-byte scratch buffer).

- Mixed packed callbacks now pass a scalar `bool` argument to Lua as a
  boolean (`true`/`false`) instead of integer `1`/`0`, matching the libffi
  callback path.

- Non-x86-64 builds (macOS arm64) compile again: the forward declarations
  of `packed_struct_fields_natural` and `packed_struct_is_natural` in
  `src/luar_ffi_call.c` were inside `#if defined(__x86_64__)` while their
  uses and definitions are outside the guard.

- CI: the optional macOS job now runs only on manual `workflow_dispatch`.
  When the hosted arm64 runner was not acquired the job was cancelled, which
  marked every push run as failed even though it is `continue-on-error`.

- Packed structs whose explicit field alignment is capped by an active
  `#pragma pack` now use the appropriate libffi or thunk path instead of
  being rejected by value (for example `#pragma pack(4)` with `packed` and
  `int b aligned(8)` uses libffi; `#pragma pack(2)` uses the stack thunk).

- Packed structs defined under an active `#pragma pack` now cap explicit
  field `aligned()` overrides by the pragma value (for example
  `#pragma pack(2)` with `__attribute__((packed))` yields a 2-byte aligned
  layout with the field at offset 2), while a lone `__attribute__((packed))`
  still honors the explicit field alignment.

- Packed structs containing a nested packed struct with unsupported field
  alignment (for example a nested `{ char a; int b aligned(8); } packed`)
  now report clear packed callback/call shape errors instead of falling
  through to a libffi layout diagnostic.

### Documentation

- Clarify in `doc/compatibility.md` that mixed multi-packed C call shapes
  with up to five packed arguments require a packed struct return; scalar
  returns are rejected clearly.

- Clarify the x86-64 packed callback matrix in `doc/compatibility.md`,
  including mixed pointer/function scalar arguments, scalar `bool`
  conversion and zero-argument packed struct returns.

### Tests

- `tests/jit/582_j4_ffi_packed_call_three_sixteen_return.lua` covers the max
  all-packed C call shape: three 16-byte packed arguments and a 16-byte
  packed return.

- `tests/jit/581_j4_ffi_packed_three_sixteen_return_c.lua` covers the
  max all-packed shape: three 16-byte packed arguments with a 16-byte
  packed return through C.

- `tests/jit/580_j4_ffi_packed_three_sixteen_c.lua` covers three 16-byte
  packed callback arguments through C.

- `tests/jit/579_j4_ffi_packed_two_args_long_long_return.lua` covers two
  packed callback arguments with a 64-bit long long return through C.

- `tests/jit/578_j4_ffi_packed_call_multi_scalar_reject.lua` covers the
  scalar-return boundary for multiple packed C call arguments.

- `tests/jit/577_j4_ffi_packed_call_mixed_five_packed.lua` covers mixed C calls
  with five packed arguments plus a scalar and a 16-byte packed return.

- `tests/jit/576_j4_ffi_packed_call_mixed_sixteen_three_packed.lua` covers
  mixed packed C calls returning a 16-byte struct with three packed
  arguments, including coroutine and repeated invocations.

- `tests/jit/575_j4_ffi_packed_mixed_sixteen_three_packed_c.lua` covers the
  worst-case mixed thunk shape: 16-byte packed return with three packed
  arguments through C.

- `tests/jit/574_j4_ffi_packed_mixed_sixteen_return_c.lua` covers mixed
  callbacks returning 16-byte non-natural packed structs through C.

- `tests/jit/573_j4_ffi_packed_mixed_pointer_two_packed_return.lua` covers a
  pointer scalar with two packed arguments returning a packed struct
  through C.

- `tests/jit/572_j4_ffi_packed_mixed_double_three_packed_return_c.lua`
  covers a double scalar plus three packed arguments returning a packed
  struct through C.

- `tests/jit/571_j4_ffi_packed_mixed_three_packed_return_c.lua` covers mixed
  scalar plus three packed arguments returning a packed struct through C.

- `tests/jit/570_j4_ffi_packed_mixed_two_packed_return_c.lua` covers mixed
  scalar plus two packed arguments returning a packed struct through C.

- `tests/jit/569_j4_ffi_packed_pointer_field_c.lua` covers packed structs
  with a pointer field in C calls and callbacks.

- `tests/jit/568_j4_ffi_packed_bool_field_c.lua` covers packed structs with a
  bool field in C calls and callbacks.

- `tests/jit/567_j4_ffi_packed_incompatible_return.lua` covers incompatible
  aggregate returns in all-packed callbacks through C.

- `tests/jit/566_j4_ffi_packed_mixed_incompatible_return.lua` covers
  incompatible aggregate returns in mixed packed callbacks through C.

- `tests/jit/565_j4_ffi_packed_mixed_float_two_packed.lua` covers a float
  scalar with two packed arguments in a mixed callback through C.

- `tests/jit/564_j4_ffi_packed_mixed_unsigned_short_return.lua` covers
  unsigned short return narrowing/wrapping in mixed packed callbacks.

- `tests/jit/563_j4_ffi_packed_mixed_float_rounding.lua` covers float
  rounding and exact values in mixed packed callbacks through C.

- `tests/jit/562_j4_ffi_packed_mixed_long_long_return.lua` covers 64-bit long
  long returns in mixed packed callbacks through C.

- `tests/jit/561_j4_ffi_packed_mixed_unsigned_char_return.lua` covers unsigned
  char return narrowing in mixed packed callbacks through C.

- `tests/jit/560_j4_ffi_packed_mixed_signed_char_return.lua` covers signed
  char return narrowing in mixed packed callbacks through C.

- `tests/jit/559_j4_ffi_packed_two_args_float_return.lua` covers two packed
  callback arguments with a float return through C.

- `tests/jit/558_j4_ffi_packed_enum_return.lua` covers signed enum returns in
  all-packed callbacks direct and through C.

- `tests/jit/557_j4_ffi_packed_mixed_func_pointer_return.lua` covers a
  function-pointer return in a mixed packed callback through C.

- `tests/jit/556_j4_ffi_packed_mixed_enum_return.lua` covers signed enum
  returns in mixed packed callbacks direct and through C.

- `tests/jit/555_j4_ffi_packed_mixed_bool_return.lua` covers bool returns in
  mixed packed callbacks direct and through C.

- `tests/jit/554_j4_ffi_packed_mixed_enum_scalar.lua` covers an enum scalar
  in a mixed packed callback through C.

- `tests/jit/553_j4_ffi_packed_mixed_signed_char_scalar.lua` covers a signed
  char scalar in a mixed packed callback through C.

- `tests/jit/552_j4_ffi_packed_mixed_long_long_scalar.lua` covers a 64-bit
  long long scalar in a mixed packed callback through C.

- `tests/jit/551_j4_ffi_packed_mixed_bool_scalar_return.lua` covers scalar
  bool arguments in mixed packed callbacks returning packed structs via C.

- `tests/jit/550_j4_ffi_packed_mixed_bool_scalar.lua` covers scalar bool
  arguments in mixed packed callbacks through C.

- `tests/jit/549_j4_ffi_packed_mixed_pointer_two_packed.lua` covers a pointer
  scalar with two packed arguments in a mixed callback through C.

- `tests/jit/548_j4_ffi_packed_mixed_func_pointer_packed_return.lua` covers
  a function-pointer scalar in a mixed packed callback returning a packed
  struct through C.

- `tests/jit/547_j4_ffi_packed_bool_return.lua` covers packed callback bool
  returns direct and through C, including error containment and tombstones.

- `tests/jit/546_j4_ffi_packed_two_args_pointer_return.lua` covers two
  packed callback arguments with a pointer return through C.

- `tests/jit/545_j4_ffi_packed_three_args_double_return.lua` covers three
  packed callback arguments with a double return through C.

- `tests/jit/544_j4_ffi_packed_three_args_void_return.lua` covers three
  packed callback arguments with a void return through C.

- `tests/jit/543_j4_ffi_packed_mixed_void_return.lua` covers a mixed packed
  callback returning void through C, including error containment.

- `tests/jit/542_j4_ffi_packed_mixed_float_return.lua` covers a mixed packed
  callback returning a float scalar through C.

- `tests/jit/541_j4_ffi_packed_mixed_pointer_return.lua` covers a mixed
  packed callback returning a pointer scalar through C.

- `tests/jit/540_j4_ffi_packed_mixed_func_pointer_scalar.lua` covers a
  function-pointer scalar argument in a mixed packed callback through C.

- `tests/jit/539_j4_ffi_packed_mixed_packed_then_pointer_scalar.lua` covers
  mixed callbacks with a packed argument before a pointer scalar returning
  an integer through C.

- `tests/jit/538_j4_ffi_packed_mixed_packed_then_pointer.lua` covers mixed
  callbacks with a packed argument before a pointer scalar returning a
  packed struct through C.

- `tests/jit/537_j4_ffi_packed_mixed_pointer_packed_return.lua` covers
  pointer scalar arguments in mixed packed callbacks returning a packed
  struct through C.

- `tests/jit/536_j4_ffi_packed_mixed_pointer_scalar.lua` covers pointer
  scalar arguments in mixed packed callbacks through C.

- `tests/jit/535_j4_ffi_packed_three_args_scalar_return.lua` covers three
  packed callback arguments with a scalar return through C.

- `tests/jit/534_j4_ffi_packed_mixed_float_packed_return.lua` covers mixed
  float scalar plus packed argument returning a packed struct through C.

- `tests/jit/533_j4_ffi_packed_mixed_packed_then_scalar.lua` covers mixed
  callbacks with a packed argument before a scalar argument returning a
  packed struct through C.

- `tests/jit/532_j4_ffi_packed_mixed_double_packed_return.lua` covers mixed
  double scalar plus packed argument returning a packed struct through C.

- `tests/jit/531_j4_ffi_packed_mixed_packed_return.lua` covers mixed scalar
  plus two or three packed arguments returning a packed struct.

- `tests/jit/530_j4_ffi_packed_mixed_scalar_packed_return.lua` covers mixed
  scalar plus packed arguments returning a packed struct through C.

- `tests/jit/529_j4_ffi_packed_mixed_three_packed_c.lua` covers mixed scalar
  plus three packed callback arguments through C.

- `tests/jit/528_j4_ffi_packed_three_args_return.lua` covers three packed
  callback arguments with a packed struct return through C.

- `tests/jit/527_j4_ffi_packed_zero_arg_return_callback.lua` covers
  zero-argument callbacks returning non-natural packed structs through C.

- `tests/jit/526_j4_ffi_pragma2_field_align_c.lua` covers `#pragma pack(2)`
  capping an explicit field alignment and its pointer-hint rejections.

- `tests/jit/525_j4_ffi_packed_union_field_align_natural.lua` covers packed
  unions with natural field alignment layout and clear rejections.

- `tests/jit/524_j4_ffi_packed_aligned_field_align_c.lua` covers packed plus
  aligned attributes combined with a field aligned override.

- `tests/jit/523_j4_ffi_pragma4_packed_union_align.lua` covers combined
  `#pragma pack(4)` and packed union field alignment layout.

- `tests/jit/522_j4_ffi_pragma4_packed_field_align_natural.lua` covers
  `#pragma pack(4)` capping a packed field alignment to natural layout.

- `tests/jit/521_j4_ffi_pragma_packed_attr_field_align.lua` covers combined
  `#pragma pack` and `__attribute__((packed))` field alignment layouts.

- `tests/jit/520_j4_ffi_pragma_pack_field_align_c.lua` covers `#pragma pack`
  capping field alignment through C calls and callbacks.

- `tests/jit/519_j4_ffi_packed_mixed_float_unaligned.lua` covers unaligned
  packed int/double struct layout and pointer-hint rejections.

- `tests/jit/518_j4_ffi_packed_mixed_float_exact_c.lua` covers packed mixed
  int/double structs with natural field offsets through C and callbacks.

- `tests/jit/517_j4_ffi_packed_float_exact_c.lua` covers packed structs with
  an exact float field through C calls and callbacks.

- `tests/jit/516_j4_ffi_packed_double_exact_c.lua` covers packed structs with
  an exact double field through C calls and callbacks.

- `tests/jit/515_j4_ffi_packed_field_align_smaller_c.lua` covers packed fields
  with smaller-than-natural alignment through C calls and callbacks.

- `tests/jit/514_j4_ffi_packed_attr_syntax_forms.lua` covers packed attribute
  syntax forms with field aligned layout, access and rejections.

- `tests/jit/513_j4_ffi_pragma_pack_union_field_align.lua` covers
  `#pragma pack` unions with field aligned layout and clear rejections.

- `tests/jit/512_j4_ffi_packed_nested_field_align_reject.lua` covers nested
  unsupported packed field alignment layout, access and clear rejections.

- `tests/jit/510_j4_ffi_packed_field_align_natural_c.lua` covers packed field
  alignment matching natural layout through libffi and C callbacks.

- `tests/jit/509_j4_ffi_packed_attr_union_field_align.lua` covers packed
  union attribute plus field aligned layout, access and clear rejections.

## [0.332.0] — 2026-12-26

### Fixed

- `__attribute__((packed))` structs now honor explicit field `aligned()`
  overrides like GCC (while `#pragma pack` still caps them), fixing layout
  size/offset mismatches such as `{ char a; int b aligned(8); } packed`
  (now 16 bytes with `b` at offset 8). Such by-value packed shapes are
  rejected with clear call/callback shape errors.

- Layout errors for packed structs with `aligned` overrides now suggest
  passing them by pointer instead of falsely claiming packed floating
  members, for both field-offset and size mismatches.

- Packed structs containing a nested packed struct with non-natural field
  offsets (for example `{ struct { char c; int i; } packed s; } packed`)
  now classify as memory-class packed shapes and use the custom thunks
  instead of failing with a misleading libffi layout error.

- Packed structs with zero-width bitfields (for example the 9-byte
  `{ char a; long long :0; char b; }` packed) are now rejected with clear
  packed call/callback shape errors instead of returning wrong values from
  C callbacks; layout and field access remain unchanged.

- Packed structs containing bitfields (for example the 1-byte
  `{ unsigned a:3; unsigned b:5; }` packed) are now rejected with clear
  packed call/callback shape errors instead of being mislaid by stack-only
  packed thunks (which previously returned wrong values through C).

- Packed structs whose fields stay naturally aligned but whose total size
  is smaller than the natural layout (for example `{ long long a; char b; }`
  packed, 9 bytes) are now rejected with clear packed call/callback shape
  errors instead of being mislaid by the stack-only packed thunks.

- Calls returning natural-layout packed integer structs (including direct
  callback calls) now use the generic libffi call path instead of the
  sret-only packed thunk, which returned zeroed aggregates for register-
  returned structs such as 16-byte `{ long long, long long }`.

- Packed integer callbacks whose layout matches natural alignment now use
  the generic libffi closure path, fixing register-passed packed arguments
  (such as a 16-byte `{ long long, long long }` struct) invoked from C.

- `ffi.callback_error()` now preserves embedded NUL bytes in error strings
  raised by callbacks, for direct, packed and C-invoked paths.

- On x86-64, unsupported packed `ffi.callback` shapes now fail with
  `ffi.callback: packed aggregate callback shape is not supported` instead
  of a misleading libffi layout diagnostic.

- On x86-64, unsupported packed call shapes now fail with
  `ffi: packed aggregate call shape is not supported` instead of a
  misleading libffi layout diagnostic.



### Tests

- `tests/jit/508_j4_ffi_packed_attr_field_align.lua` covers packed attribute
  plus field aligned layout, access and clear by-value rejections.

- `tests/jit/507_j4_ffi_packed_nested_natural_c.lua` covers packed outer
  structs with nested natural struct fields through C and callbacks.

- `tests/jit/506_j4_ffi_packed_natural_return_two_scalars.lua` covers natural
  packed struct returns with two scalar arguments, coroutines and tombstones.

- `tests/jit/505_j4_ffi_packed_natural_return_scalar_arg.lua` covers natural
  packed struct returns with scalar callback arguments through libffi.

- `tests/jit/504_j4_ffi_packed_array_truncated.lua` covers truncated packed
  structs with array fields and clear rejection shapes.

- `tests/jit/503_j4_ffi_packed_array_field_c.lua` covers packed structs with
  array fields in C calls and callbacks, NUL errors and tombstones.

- `tests/jit/502_j4_ffi_packed_nested_return_c.lua` covers nested packed
  struct callback returns direct and through C, NUL errors and tombstones.

- `tests/jit/501_j4_ffi_packed_aligned_diagnostic.lua` covers packed+aligned
  layout diagnostics for callbacks, casts and calls.

- `tests/jit/499_j4_ffi_packed_nested_layout_c.lua` covers nested packed
  struct arguments and callbacks through C, NUL errors and recovery.

- `tests/jit/498_j4_ffi_packed_union_float_calls.lua` covers packed floating
  union arguments, returns and coroutine calls through C.

- `tests/jit/497_j4_ffi_packed_zero_width_shapes.lua` covers packed
  zero-width bitfield layout and clear call/callback rejections.

- `tests/jit/496_j4_ffi_pragma_pack_reject_shapes.lua` covers `#pragma pack`
  rejections for size-truncated and bitfield packed aggregates.

- `tests/jit/495_j4_ffi_packed_bitfield_more_shapes.lua` covers packed
  bitfield return callback/cast/call and union argument rejections.

- `tests/jit/494_j4_ffi_packed_bitfield_shapes.lua` covers clear rejections
  for packed bitfield callbacks/casts/calls and layout preservation.

- `tests/jit/493_j4_ffi_packed_register_truncated.lua` covers clear
  rejections for aligned but size-truncated packed structs and recovery.

- `tests/jit/492_j4_ffi_packed_natural_sixteen_calls.lua` covers 16-byte
  natural packed call arguments, returns and coroutine calls.

- `tests/jit/491_j4_ffi_packed_natural_call_shapes.lua` covers natural packed
  call arguments, returns, coroutines and mixed scalar shapes.

- `tests/jit/490_j4_ffi_packed_natural_return_callback.lua` covers natural
  packed struct returns through direct and C callback calls, `cb:set` and
  NUL errors.

- `tests/jit/489_j4_ffi_packed_natural_mixed_callback.lua` covers natural
  packed plus scalar callbacks through libffi, active set and NUL errors.

- `tests/jit/487_j4_ffi_packed_sixteen_byte_boundary.lua` covers the
  16-byte natural-aligned packed callback boundary and 17-byte rejection.

- `tests/jit/486_j4_ffi_pragma_pack_callback.lua` covers `#pragma pack`
  callback support and clear errors for unsupported packed shapes.

- `tests/jit/485_j4_ffi_packed_union_int_shapes.lua` covers packed integer
  union argument and return shape rejections with recovery.

- `tests/jit/484_j4_ffi_packed_union_float_coroutine.lua` covers packed
  floating union callbacks in coroutines, NUL errors and recovery.

- `tests/jit/483_j4_ffi_packed_union_float_return_kinds.lua` covers struct,
  nil and table returns from packed union callbacks and recovery.

- `tests/jit/482_j4_ffi_packed_union_float_bad_return.lua` covers
  same-size union acceptance and invalid packed union callback returns.

- `tests/jit/481_j4_ffi_packed_union_float_return_c.lua` covers packed floating
  union callback returns direct and through C, errors and tombstones.

- `tests/jit/480_j4_ffi_packed_union_float_c.lua` covers packed floating
  union callbacks invoked by C, `cb:set`, NUL errors and tombstones.

- `tests/jit/479_j4_ffi_packed_union_edges.lua` covers packed union
  callback/call rejections and working floating packed union callbacks.

- `tests/jit/478_j4_ffi_packed_aggregate_edges.lua` covers oversized packed
  callback shapes and packed floating aggregate error hints.

- `tests/jit/477_j4_ffi_cast_packed_callback_reject.lua` covers `ffi.cast`
  function-pointer rejection for unsupported packed callback shapes.

- `tests/jit/476_j4_ffi_packed_call_shape_reject.lua` covers clear packed
  call errors for unsupported shapes and recovery.

### Tests

- `tests/jit/475_j4_ffi_packed_callback_shape_reject.lua` covers clear
  packed callback errors for unsupported shapes and recovery.

- `tests/jit/474_j4_ffi_packed_mixed_three_void_nul_c.lua` covers embedded-NUL
  errors in scalar plus three packed void callbacks.

- `tests/jit/473_j4_ffi_packed_mixed_three_void_error_c.lua` covers
  non-string errors from scalar plus three packed void callbacks.

- `tests/jit/472_j4_ffi_packed_mixed_three_nul_c.lua` covers embedded-NUL
  errors in scalar plus three packed callbacks, direct and via C.

- `tests/jit/471_j4_ffi_packed_mixed_three_nonstring_error_c.lua` covers
  non-string errors from scalar plus three packed callbacks.

- `tests/jit/470_j4_ffi_packed_mixed_three_errno_c.lua` covers `ffi.errno`
  from scalar plus three packed callbacks invoked by C.

- `tests/jit/469_j4_ffi_packed_mixed_three_function_pointer_c.lua` covers
  scalar plus three packed function-pointer returns and NULL tombstones.

- `tests/jit/468_j4_ffi_packed_mixed_three_float_c.lua` covers scalar plus
  three packed float returns, self-free rejection and zero tombstones.

- `tests/jit/467_j4_ffi_packed_mixed_three_uint32_c.lua` covers scalar plus
  three packed uint32 returns, narrowing and zero tombstones.

- `tests/jit/466_j4_ffi_packed_mixed_three_int32_c.lua` covers scalar plus
  three packed int32 returns, narrowing and zero tombstones.

- `tests/jit/465_j4_ffi_packed_mixed_three_uint16_c.lua` covers scalar plus
  three packed uint16 returns, narrowing and zero tombstones.

- `tests/jit/464_j4_ffi_packed_mixed_three_int16_c.lua` covers scalar plus
  three packed int16 returns, narrowing and zero tombstones.

- `tests/jit/463_j4_ffi_packed_mixed_three_uint8_c.lua` covers scalar plus
  three packed uint8 returns, narrowing and zero tombstones.

- `tests/jit/462_j4_ffi_packed_mixed_three_int8_c.lua` covers scalar plus
  three packed int8 returns, narrowing and zero tombstones.

- `tests/jit/461_j4_ffi_packed_mixed_three_uint64_c.lua` covers scalar plus
  three packed uint64 returns, self-free rejection and zero tombstones.

- `tests/jit/460_j4_ffi_packed_mixed_three_int64_c.lua` covers scalar plus
  three packed int64 returns, self-free rejection and zero tombstones.

- `tests/jit/459_j4_ffi_packed_mixed_three_enum_c.lua` covers scalar plus
  three packed enum returns, self-free rejection and zero tombstones.

- `tests/jit/458_j4_ffi_packed_mixed_three_bool_c.lua` covers scalar plus
  three packed bool returns, self-free rejection and false tombstones.

- `tests/jit/457_j4_ffi_packed_mixed_three_string_c.lua` covers scalar plus
  three packed string returns, self-free rejection and NULL tombstones.

- `tests/jit/456_j4_ffi_packed_mixed_three_pointer_c.lua` covers scalar plus
  three packed pointer returns, self-free rejection and NULL tombstones.

- `tests/jit/455_j4_ffi_packed_mixed_three_void_c.lua` covers scalar plus
  three packed void callbacks invoked from C, errors and tombstones.

- `tests/jit/454_j4_ffi_packed_mixed_three_double_c.lua` covers scalar plus
  three packed callbacks returning double, self-free rejection and tombstones.

- `tests/jit/453_j4_ffi_packed_mixed_three_c.lua` covers scalar plus three
  packed callback arguments, self-free rejection, active set and NUL errors.

- `tests/jit/452_j4_ffi_packed_recursive_c_set.lua` covers `cb:set` during an
  active C-invoked packed callback, rejected sets and NUL errors.

- `tests/jit/451_j4_ffi_packed_recursive_c_active.lua` covers C-invoked
  recursive packed callbacks, active free guards and recursive NUL errors.

- `tests/jit/450_j4_ffi_packed_recursive_active.lua` covers recursive packed
  callbacks, active free guards and recursive NUL errors.

- `tests/jit/449_j4_ffi_packed_active_set.lua` covers `cb:set` during an
  active packed callback, rejected sets and NUL error receivers.

- `tests/jit/448_j4_ffi_callback_active_set.lua` covers `cb:set` during an
  active callback, rejected non-function sets and NUL error receivers.

- `tests/jit/447_j4_ffi_callback_recursive_active.lua` covers recursive
  callback active guards, contained active free and recursive NUL errors.

- `tests/jit/446_j4_ffi_callback_error_nul_edges.lua` covers empty error
  strings, NUL-only edges and GC survival of NUL error strings.

- `tests/jit/445_j4_ffi_callback_error_nul_paths_c.lua` covers embedded NUL
  callback errors across nested, coroutine, long-string and aggregate paths.

- `tests/jit/444_j4_ffi_callback_error_nul.lua` covers embedded NUL bytes in
  callback error strings across packed and scalar direct/C paths.

- `tests/jit/443_j4_ffi_callback_nonstring_returns_c.lua` covers non-string
  errors across double, pointer, void and `set` callback returns.

- `tests/jit/442_j4_ffi_callback_nonstring_error_c.lua` covers non-string
  errors from scalar callbacks, including C-invoked fallback.

- `tests/jit/441_j4_ffi_packed_nonstring_error_c.lua` covers non-string
  callback errors (`table`, `nil`, number, boolean) and C-invoked fallback.

- `tests/jit/440_j4_ffi_packed_three_uint32_errno_c.lua` covers `ffi.errno`
  from three-packed uint32 callbacks invoked by C.

- `tests/jit/439_j4_ffi_packed_three_int32_errno_c.lua` covers `ffi.errno`
  from three-packed int32 callbacks invoked by C.

- `tests/jit/438_j4_ffi_packed_three_uint16_errno_c.lua` covers `ffi.errno`
  from three-packed uint16 callbacks invoked by C.

- `tests/jit/437_j4_ffi_packed_three_int16_errno_c.lua` covers `ffi.errno`
  from three-packed int16 callbacks invoked by C.

- `tests/jit/436_j4_ffi_packed_three_uint8_errno_c.lua` covers `ffi.errno`
  from three-packed uint8 callbacks invoked by C.

- `tests/jit/435_j4_ffi_packed_three_int8_errno_c.lua` covers `ffi.errno` from
  three-packed int8 callbacks invoked by C.

- `tests/jit/434_j4_ffi_packed_three_data_pointer_errno_c.lua` covers
  `ffi.errno` from three-packed data-pointer callbacks invoked by C.

- `tests/jit/433_j4_ffi_packed_three_function_pointer_errno_c.lua` covers
  `ffi.errno` from three-packed function-pointer callbacks invoked by C.

- `tests/jit/432_j4_ffi_packed_three_string_errno_c.lua` covers `ffi.errno` from
  three-packed string callbacks invoked by C.

- `tests/jit/431_j4_ffi_packed_three_uint64_errno_c.lua` covers `ffi.errno` from
  three-packed uint64 callbacks invoked by C.

- `tests/jit/430_j4_ffi_packed_three_int64_errno_c.lua` covers `ffi.errno` from
  three-packed int64 callbacks invoked by C.

- `tests/jit/429_j4_ffi_packed_three_bool_errno_c.lua` covers `ffi.errno` from
  three-packed bool callbacks invoked by C.

- `tests/jit/428_j4_ffi_packed_three_enum_errno_c.lua` covers `ffi.errno` from
  three-packed enum callbacks invoked by C.

- `tests/jit/427_j4_ffi_packed_three_double_errno_c.lua` covers `ffi.errno` from
  three-packed double callbacks invoked by C.

- `tests/jit/426_j4_ffi_packed_three_float_errno_c.lua` covers `ffi.errno` from
  three-packed float callbacks invoked by C.

- `tests/jit/425_j4_ffi_packed_three_uint32_c.lua` covers three-packed uint32
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/424_j4_ffi_packed_three_int32_c.lua` covers three-packed int32
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/423_j4_ffi_packed_three_uint16_c.lua` covers three-packed uint16
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/422_j4_ffi_packed_three_int16_c.lua` covers three-packed int16
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/421_j4_ffi_packed_three_uint8_c.lua` covers three-packed uint8
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/420_j4_ffi_packed_three_int8_c.lua` covers three-packed int8
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/419_j4_ffi_packed_three_enum_c.lua` covers three-packed enum
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/418_j4_ffi_packed_three_bool_c.lua` covers three-packed bool
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/417_j4_ffi_packed_three_string_c.lua` covers three-packed string
  callbacks invoked from C, self-free rejection and NULL tombstones.

- `tests/jit/416_j4_ffi_packed_three_function_pointer_c.lua` covers three-packed
  function-pointer callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/415_j4_ffi_packed_three_uint64_c.lua` covers three-packed uint64
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/414_j4_ffi_packed_three_int64_c.lua` covers three-packed int64
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/413_j4_ffi_packed_three_float_c.lua` covers three-packed float
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/412_j4_ffi_packed_three_double_c.lua` covers three-packed double
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/411_j4_ffi_packed_mixed_void_c.lua` covers mixed packed void
  callbacks invoked from C, error containment and tombstones.

- `tests/jit/410_j4_ffi_packed_three_void_c.lua` covers three-packed void
  callbacks invoked from C, error containment and tombstones.

- `tests/jit/409_j4_ffi_packed_three_int_c.lua` covers three-packed int callbacks
  invoked from C, self-free rejection and tombstones.

- `tests/jit/408_j4_ffi_packed_three_pointer_c.lua` covers three-packed
  data-pointer callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/407_j4_ffi_packed_mixed_void_errno_c.lua` covers `ffi.errno` from
  mixed scalar/packed `void` callbacks invoked by C.

- `tests/jit/406_j4_ffi_packed_three_void_errno_c.lua` covers `ffi.errno` from
  three-packed `void` callbacks invoked by C.

- `tests/jit/405_j4_ffi_packed_void_errno_c.lua` covers `ffi.errno` from packed
  void callbacks invoked by C.

- `tests/jit/404_j4_ffi_packed_uint64_errno_c.lua` covers `ffi.errno` from packed
  uint64 callbacks invoked by C.

- `tests/jit/403_j4_ffi_packed_int64_errno_c.lua` covers `ffi.errno` from packed
  int64 callbacks invoked by C.

- `tests/jit/402_j4_ffi_packed_data_pointer_errno_c.lua` covers `ffi.errno`
  from packed data-pointer callbacks invoked by C.

- `tests/jit/401_j4_ffi_packed_function_pointer_errno_c.lua` covers `ffi.errno`
  from packed function-pointer callbacks invoked by C.

- `tests/jit/400_j4_ffi_packed_string_errno_c.lua` covers `ffi.errno` from packed
  string callbacks invoked by C.

- `tests/jit/399_j4_ffi_packed_float_errno_c.lua` covers `ffi.errno` from packed
  float callbacks invoked by C.

- `tests/jit/398_j4_ffi_packed_enum_errno_c.lua` covers `ffi.errno` from packed
  enum callbacks invoked by C.


## [0.331.0] — 2026-12-23

### Fixed

- Direct Lua calls to packed-argument callbacks with multiple packed
  arguments now support `void` returns (and error containment) instead of
  failing with a packed-layout error.

- Direct Lua calls to packed-argument callbacks now accept pointer and
  function-pointer return types with multiple packed arguments instead of
  failing with a packed-layout error; erroring receivers return NULL.

- Calling a NULL function pointer cdata now raises
  `ffi: attempt to call a NULL function pointer` instead of crashing.


### Tests

- `tests/jit/397_j4_ffi_packed_bool_errno_c.lua` covers `ffi.errno` from packed
  bool callbacks invoked by C.

- `tests/jit/368_j4_ffi_packed_callback_self_free_c.lua` keeps the C-held
  replacement callback alive while the helper retains its pointer.

- `tests/jit/396_j4_ffi_packed_double_errno_c.lua` covers `ffi.errno` from packed
  double callbacks invoked by C.

- `tests/jit/395_j4_ffi_packed_errno_c.lua` covers `ffi.errno` set by packed
  callbacks invoked from C, including error containment.

- `tests/jit/394_j4_ffi_packed_uint32_c.lua` covers packed uint32 callbacks
  invoked from C, self-free rejection and tombstones.

- `tests/jit/393_j4_ffi_packed_int32_c.lua` covers packed int32 callbacks
  invoked from C, self-free rejection and tombstones.

- `tests/jit/392_j4_ffi_packed_uint16_c.lua` covers packed uint16 callbacks
  invoked from C, self-free rejection and tombstones.

- `tests/jit/391_j4_ffi_packed_int16_c.lua` covers packed int16 callbacks
  invoked from C, self-free rejection and tombstones.

- `tests/jit/390_j4_ffi_packed_uint8_c.lua` covers packed uint8 callbacks
  invoked from C, self-free rejection and tombstones.

- `tests/jit/389_j4_ffi_packed_int8_c.lua` covers packed int8 callbacks invoked
  from C, self-free rejection and tombstones.

- `tests/jit/388_j4_ffi_packed_uint64_c.lua` covers packed uint64 callbacks
  invoked from C, self-free rejection and tombstones.

- `tests/jit/387_j4_ffi_packed_int64_c.lua` covers packed int64 callbacks invoked
  from C, self-free rejection and tombstones.

- `tests/jit/386_j4_ffi_packed_float_c.lua` covers packed float callbacks invoked
  from C, self-free rejection and tombstones.

- `tests/jit/385_j4_ffi_packed_enum_c.lua` covers packed enum callbacks invoked
  from C, self-free rejection and tombstones.

- `tests/jit/384_j4_ffi_packed_bool_c.lua` covers packed bool callbacks invoked
  from C, self-free rejection and tombstones.

- `tests/jit/383_j4_ffi_packed_data_pointer_c.lua` covers packed data-pointer
  callbacks invoked from C, self-free rejection and NULL tombstones.

- `tests/jit/382_j4_ffi_packed_string_c.lua` covers packed string callbacks
  invoked from C, self-free rejection and NULL tombstones.

- `tests/jit/381_j4_ffi_packed_function_pointer_c.lua` covers packed
  function-pointer callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/380_j4_ffi_packed_double_self_free_c.lua` covers packed double
  callbacks invoked from C, self-free rejection and tombstones.

- `tests/jit/379_j4_ffi_packed_float_self_free_coroutine.lua` checks self-free
  rejection for packed float callbacks in coroutines.

- `tests/jit/378_j4_ffi_packed_bool_self_free_coroutine.lua` checks self-free
  rejection for packed bool callbacks in coroutines.

- `tests/jit/377_j4_ffi_packed_double_self_free_coroutine.lua` checks self-free
  rejection for packed double callbacks in coroutines.

- `tests/jit/376_j4_ffi_packed_int_self_free_coroutine.lua` checks self-free
  rejection for packed int callbacks in coroutines.

- `tests/jit/375_j4_ffi_packed_enum_self_free_coroutine.lua` checks self-free
  rejection for packed enum callbacks in coroutines.

- `tests/jit/374_j4_ffi_packed_string_self_free_coroutine.lua` checks self-free
  rejection for packed string callbacks in coroutines.

- `tests/jit/373_j4_ffi_packed_three_void_self_free_coroutine.lua` checks
  self-free rejection for three-packed `void` callbacks in coroutines.

- `tests/jit/372_j4_ffi_packed_mixed_void_self_free_coroutine.lua` checks
  self-free rejection for mixed packed `void` callbacks in coroutines.

- `tests/jit/371_j4_ffi_packed_data_pointer_self_free_coroutine.lua` checks
  self-free rejection for packed data-pointer callbacks in coroutines.

- `tests/jit/370_j4_ffi_packed_pointer_self_free_coroutine.lua` checks self-free
  rejection for packed function-pointer callbacks inside coroutines.

- `tests/jit/369_j4_ffi_packed_void_self_free_coroutine.lua` checks self-free
  rejection for packed `void` callbacks inside coroutines.

- `tests/jit/368_j4_ffi_packed_callback_self_free_c.lua` checks packed callback
  self-free rejection when invoked from C and later tombstones.

- `tests/jit/367_j4_ffi_packed_callback_tombstone.lua` checks C-invoked packed
  callbacks still return zero after `cb:free()`.

- `tests/jit/366_j4_ffi_packed_three_void_self_free.lua` checks self-free
  rejection for three-packed-argument `void` callbacks.

- `tests/jit/365_j4_ffi_packed_mixed_void_self_free.lua` checks self-free rejection
  for mixed packed `void` callbacks.

- `tests/jit/364_j4_ffi_packed_enum_self_free.lua` checks self-free rejection for
  enum-returning packed callbacks.

- `tests/jit/363_j4_ffi_packed_enum_error.lua` covers errors in enum-returning
  packed callbacks and receiver recovery.

- `tests/jit/362_j4_ffi_packed_string_self_free.lua` checks self-free rejection for
  string-returning packed callbacks.

- `tests/jit/361_j4_ffi_packed_bool_self_free.lua` checks self-free rejection for
  bool-returning packed callbacks.

- `tests/jit/360_j4_ffi_packed_double_self_free.lua` checks self-free rejection
  for double-returning packed callbacks.

- `tests/jit/359_j4_ffi_packed_int_self_free.lua` checks self-free rejection for
  int-returning packed callbacks.

- `tests/jit/358_j4_ffi_packed_data_pointer_self_free.lua` checks self-free
  rejection for packed data-pointer callbacks.

- `tests/jit/357_j4_ffi_packed_pointer_self_free.lua` checks that a packed
  function-pointer callback cannot free itself while active.

- `tests/jit/356_j4_ffi_packed_void_self_free.lua` checks that a packed `void`
  callback cannot free itself while active.

- `tests/jit/355_j4_ffi_packed_mixed_void_errno.lua` covers `ffi.errno` with
  mixed packed `void` callbacks, errors and recovery.

- `tests/jit/354_j4_ffi_packed_void_errno.lua` covers `ffi.errno` with packed
  `void` callbacks, including errors and recovery.

- `tests/jit/353_j4_ffi_packed_three_void_coroutine.lua` covers three packed `void`
  callbacks from coroutines, including contained errors.

- `tests/jit/352_j4_ffi_packed_void_coroutine.lua` covers two packed `void`
  callbacks from coroutines, including contained errors.

- `tests/jit/351_j4_ffi_packed_mixed_void_coroutine.lua` covers mixed packed
  `void` callbacks from coroutines, including contained errors.

- `tests/jit/350_j4_ffi_packed_mixed_void_return.lua` covers mixed scalar and
  packed arguments with `void` returns, side effects and errors.

- `tests/jit/349_j4_ffi_packed_three_args_void_return.lua` covers three packed
  arguments with `void` returns, side effects and error containment.

- `tests/jit/348_j4_ffi_packed_void_return.lua` covers two packed arguments
  with `void` returns, side effects and error containment.

- `tests/jit/347_j4_ffi_packed_float_error.lua` covers errors in float-returning
  packed callbacks and receiver recovery.

- `tests/jit/346_j4_ffi_packed_double_error.lua` covers errors in double-returning
  packed callbacks and receiver recovery.

- `tests/jit/345_j4_ffi_packed_int_error.lua` covers errors in int-returning
  packed callbacks and receiver recovery.

- `tests/jit/344_j4_ffi_packed_bool_error.lua` covers errors in bool-returning
  packed callbacks and receiver recovery.

- `tests/jit/343_j4_ffi_packed_enum_return.lua` covers enum-returning packed
  callbacks in hot loops and receiver replacement.

- `tests/jit/342_j4_ffi_packed_uint64_return.lua` covers uint64-returning packed
  callbacks in hot loops and receiver replacement.

- `tests/jit/341_j4_ffi_packed_int64_return.lua` covers int64-returning packed
  callbacks in hot loops and receiver replacement.

- `tests/jit/340_j4_ffi_packed_uint32_return.lua` covers uint32 narrowing of packed
  callback results in hot loops.

- `tests/jit/339_j4_ffi_packed_int32_return.lua` covers int32 narrowing of packed
  callback results in hot loops.

- `tests/jit/338_j4_ffi_packed_uint16_return.lua` covers uint16 narrowing of packed
  callback results in hot loops.

- `tests/jit/337_j4_ffi_packed_int16_return.lua` covers int16 narrowing of packed
  callback results in hot loops.

- `tests/jit/336_j4_ffi_packed_uint8_return.lua` covers uint8 narrowing of packed
  callback results in hot loops.

- `tests/jit/335_j4_ffi_packed_int8_return.lua` covers int8 narrowing of packed
  callback results in hot loops.

- `tests/jit/334_j4_ffi_packed_bool_return.lua` covers numeric `_Bool` results
  from packed callbacks in hot loops.

- `tests/jit/333_j4_ffi_packed_float_return.lua` covers 4-byte float rounding
  for packed callbacks and receiver replacement.

- `tests/jit/332_j4_ffi_packed_double_return.lua` covers double-returning packed
  callbacks in hot loops and receiver replacement.

- `tests/jit/331_j4_ffi_packed_mixed_roundtrip_errno.lua` combines mixed packed
  C round-trip callbacks, coroutines and `ffi.errno`.

- `tests/jit/330_j4_ffi_packed_roundtrip_errno.lua` combines packed C
  round-trip callbacks, coroutines and `ffi.errno`.

- `tests/jit/329_j4_ffi_packed_mixed_roundtrip_coroutine.lua` covers C
  round-tripped function pointers from mixed packed callbacks in coroutines.

- `tests/jit/328_j4_ffi_packed_roundtrip_coroutine.lua` covers C round-tripped
  function pointers from packed callbacks in coroutines.

- `tests/jit/327_j4_ffi_packed_mixed_pointer_coroutine_errno.lua` combines mixed
  packed pointer callbacks and `ffi.errno` in coroutines.

- `tests/jit/326_j4_ffi_packed_mixed_void_pointer_coroutine.lua` covers mixed packed
  `void *` callbacks, errors and recovery from coroutines.

- `tests/jit/325_j4_ffi_packed_mixed_function_pointer_coroutine.lua` covers mixed
  packed function-pointer callbacks, errors and recovery from coroutines.

- `tests/jit/324_j4_ffi_packed_mixed_pointer_coroutine.lua` covers mixed packed
  pointer callbacks, errors and recovery from coroutines.

- `tests/jit/323_j4_ffi_packed_mixed_errno_error.lua` verifies errno retention
  on erroring mixed packed pointer callbacks.

- `tests/jit/322_j4_ffi_packed_mixed_errno.lua` combines mixed packed pointer
  callback returns with `ffi.errno`.

- `tests/jit/321_j4_ffi_packed_pointer_errno_error.lua` verifies errno retention
  on erroring packed data-pointer callbacks.

- `tests/jit/320_j4_ffi_packed_pointer_errno.lua` combines packed data-pointer
  callback returns with `ffi.errno`.

- `tests/jit/319_j4_ffi_packed_mixed_string_coroutine.lua` covers mixed packed
  string callbacks, errors and recovery from coroutines.

- `tests/jit/318_j4_ffi_packed_string_coroutine.lua` covers packed string
  callbacks, errors and recovery from coroutines.

- `tests/jit/317_j4_ffi_packed_mixed_string.lua` covers mixed scalar and packed
  arguments returning `const char *`, loops and errors.

- `tests/jit/316_j4_ffi_packed_three_args_string.lua` covers three packed
  arguments returning `const char *`, loops, NULL and errors.

- `tests/jit/315_j4_ffi_packed_pointer_coroutine.lua` covers packed data-pointer
  callbacks, errors and recovery from coroutines.

- `tests/jit/314_j4_ffi_packed_mixed_void_pointer.lua` covers mixed scalar and
  packed arguments returning `void *`, loops and errors.

- `tests/jit/313_j4_ffi_packed_mixed_pointer.lua` covers mixed scalar and packed
  arguments returning data pointers, loops and errors.

- `tests/jit/312_j4_ffi_packed_mixed_function_pointer.lua` covers mixed scalar and
  packed arguments returning function pointers, loops and errors.

- `tests/jit/311_j4_ffi_packed_three_args_void_pointer.lua` covers three packed
  arguments returning `void *`, loops, NULL and errors.

- `tests/jit/310_j4_ffi_packed_three_args_pointer.lua` covers three packed
  arguments returning data pointers, loops, NULL and errors.

- `tests/jit/309_j4_ffi_packed_pointer_string.lua` covers packed callbacks
  returning `const char *` strings, loops, NULL and errors.

- `tests/jit/308_j4_ffi_packed_two_args_pointer.lua` covers two packed arguments
  returning data pointers, loops, NULL and errors.

- `tests/jit/307_j4_ffi_packed_three_args_function_pointer.lua` covers three
  packed arguments with function-pointer returns, loops and errors.

- `tests/jit/306_j4_ffi_packed_two_args_function_pointer.lua` covers two packed
  arguments with function-pointer returns, loops, NULL and errors.

- `tests/jit/305_j4_ffi_packed_two_args_loop.lua` calls packed callbacks with
  two packed arguments in hot loops.

- `tests/jit/304_j4_ffi_packed_function_pointer_coroutine_error.lua` covers errors
  in packed function-pointer callbacks called from coroutines.

- `tests/jit/303_j4_ffi_packed_function_pointer_coroutine.lua` calls packed
  callback function-pointer returns from coroutines.

- `tests/jit/302_j4_ffi_packed_function_pointer_roundtrip.lua` returns C
  round-tripped function pointers from packed callbacks.

- `tests/jit/301_j4_ffi_packed_function_pointer_errno_error.lua` verifies errno
  retention on erroring packed callbacks returning function pointers.

- `tests/jit/300_j4_ffi_packed_function_pointer_errno.lua` combines packed
  callback function-pointer returns with `ffi.errno`.

- `tests/jit/299_j4_ffi_packed_function_pointer_error.lua` covers errors in
  packed callbacks returning function pointers and recovery.

- `tests/jit/298_j4_ffi_packed_function_pointer_loop.lua` calls packed callback
  function-pointer returns in hot loops.

- `tests/jit/297_j4_ffi_packed_function_pointer.lua` covers packed-argument
  callbacks returning live/NULL function pointers.

- `tests/jit/296_j4_ffi_function_pointer_roundtrip_error.lua` covers errors in
  C round-tripped function-pointer callbacks and recovery.

- `tests/jit/295_j4_ffi_function_pointer_roundtrip_loop.lua` calls C
  round-tripped function pointers in hot loops.

- `tests/jit/294_j4_ffi_function_pointer_errno_error.lua` verifies errno written
  before an erroring function-pointer callback remains visible.

- `tests/jit/293_j4_ffi_function_pointer_errno.lua` combines function-pointer
  callback returns with `ffi.errno` visibility.

- `tests/jit/292_j4_ffi_function_pointer_error_loop.lua` covers erroring
  function-pointer callbacks and recovery in hot loops.

- `tests/jit/291_j4_ffi_function_pointer_loop.lua` calls function-pointer
  callbacks in loops, including NULL and restored receivers.

- `tests/jit/290_j4_ffi_function_pointer_coroutine.lua` calls function-pointer
  returning callbacks from coroutines.

- `tests/jit/289_j4_ffi_function_pointer_callback.lua` returns C round-tripped
  live/NULL function pointers from callbacks.

- `tests/jit/288_j4_ffi_function_pointer_roundtrip.lua` round-trips NULL and
  live function pointers through a C helper.

- `tests/jit/287_j4_ffi_null_function_vararg.lua` passes NULL and live function
  pointers through a C variadic argument.

- `tests/jit/286_j4_ffi_null_function_arg.lua` passes NULL function pointers to a
  C function and verifies they arrive as NULL.

- `tests/jit/285_j4_ffi_null_function_types.lua` compares NULL function
  pointers of different signatures.

- `tests/jit/284_j4_ffi_null_function_compare.lua` compares NULL and non-NULL
  function pointers for equality.

- `tests/jit/283_j4_ffi_null_function_tostring.lua` checks NULL function-pointer
  tostring and self-equality behavior.

- `tests/jit/282_j4_ffi_null_function_equality.lua` checks NULL function-pointer
  equality with `nil`/`ffi.NULL` and its cdata type.

- `tests/jit/281_j4_ffi_null_void_function.lua` checks NULL rejection for a
  `void (*)(void)` pointer with and without arguments.

- `tests/jit/280_j4_ffi_null_variadic_function.lua` checks NULL rejection for
  variadic function pointers before argument validation.

- `tests/jit/279_j4_ffi_null_function_args.lua` checks the NULL function-pointer
  guard runs before arity validation.

- `tests/jit/278_j4_ffi_null_function_packed_callback.lua` calls a NULL function
  pointer inside a packed-argument callback.

- `tests/jit/277_j4_ffi_null_function_in_callback.lua` calls a NULL function
  pointer inside a Lua callback and checks error containment.

- `tests/jit/276_j4_ffi_c_null_function_coroutine.lua` covers a C-returned
  NULL function pointer called inside a coroutine.

- `tests/jit/275_j4_ffi_null_function_coroutine.lua` covers NULL function
  pointer calls inside a coroutine.

- `tests/jit/274_j4_ffi_c_null_function.lua` covers a NULL function pointer
  returned by a C function and repeated rejection under pcall.

- `tests/jit/273_j4_ffi_null_function_loop.lua` repeats NULL function-pointer
  calls under pcall and checks the Lua error.

- `tests/jit/272_j4_ffi_call_null_function.lua` covers NULL function-pointer
  calls and verifies the Lua error instead of a crash.

- `tests/jit/271_j4_ffi_callback_function_pointer_nil.lua` checks NULL function
  pointer returns and restoring a callable pointer.

- `tests/jit/270_j4_ffi_callback_function_pointer.lua` covers function-pointer
  callback returns, nil and receiver replacement.

- `tests/jit/269_j4_ffi_callback_void_pointer.lua` covers void-pointer callback
  returns, nil and receiver replacement.

- `tests/jit/268_j4_ffi_callback_pointer_set_nil.lua` checks a nil receiver
  result clears a pointer-returning callback.

- `tests/jit/267_j4_ffi_callback_pointer_return_values.lua` checks cdata pointer
  returns versus Lua strings becoming NULL.

- `tests/jit/266_j4_ffi_callback_bool_set_values.lua` covers string/zero/nonzero
  receiver results through a bool callback signature.

- `tests/jit/265_j4_ffi_callback_set_int_to_bool.lua` checks integer receiver
  results converted through a bool callback signature.

- `tests/jit/264_j4_ffi_callback_set_int_to_double.lua` checks integer receiver
  results converted through a double callback signature.

- `tests/jit/263_j4_ffi_callback_set_bad_return.lua` checks that an invalid
  receiver result becomes zero through an int callback signature.

- `tests/jit/262_j4_ffi_callback_set_float_to_int.lua` checks that a float
  receiver result is truncated through an int callback signature.

- `tests/jit/261_j4_ffi_callback_set_return_type.lua` documents that `cb:set`
  keeps the original callback return type when converting the result.

- `tests/jit/260_j4_ffi_callback_uint32_loop.lua` covers int32 and uint32
  callback returns in hot loops.

- `tests/jit/259_j4_ffi_callback_uint16_loop.lua` covers uint16-return
  callbacks in hot loops and wraparound.

- `tests/jit/258_j4_ffi_callback_int16_loop.lua` covers int16-return callbacks
  in hot loops and wraparound.

- `tests/jit/257_j4_ffi_callback_uint8_loop.lua` covers uint8-return callbacks
  in hot loops, wraparound and receiver replacement.

- `tests/jit/256_j4_ffi_callback_int8_loop.lua` covers int8-return callbacks
  in hot loops and receiver replacement.

- `tests/jit/255_j4_ffi_callback_uint64_loop.lua` covers uint64-return
  callbacks in hot loops and receiver replacement.

- `tests/jit/254_j4_ffi_callback_int64_loop.lua` covers int64-return callbacks
  in hot loops and receiver replacement.

- `tests/jit/253_j4_ffi_callback_enum_loop.lua` covers enum-return callbacks
  in hot loops and receiver replacement.

- `tests/jit/252_j4_ffi_callback_bool_loop.lua` covers bool-return callbacks
  in hot loops and receiver replacement.

- `tests/jit/251_j4_ffi_callback_float_loop.lua` covers float-return callbacks
  in hot loops and receiver replacement.

- `tests/jit/250_j4_ffi_callback_double_loop.lua` covers double-return callbacks
  in hot loops and receiver replacement.

- The new JIT/FFI callback tests restore `jit.opt` defaults (`ir=0`,
  `hotloop=56`, `hotexit=10`, `table=1`, `tint=1`) so later test files do not
  inherit IR-only options.

- `tests/jit/249_j4_ffi_callback_pointer_recursive.lua` calls a recursive
  pointer-returning callback in a hot loop.

- `tests/jit/248_j4_ffi_callback_pointer_set_loop.lua` swaps pointer-returning
  callbacks and runs the new one in a hot loop.

- `tests/jit/247_j4_ffi_callback_pointer_error_loop.lua` covers erroring
  pointer-return callbacks and recovery in loops.

- `tests/jit/246_j4_ffi_callback_pointer_loop.lua` covers pointer-return
  callbacks in loops and NULL tombstones.

- `tests/jit/245_j4_ffi_callback_struct_error_loop.lua` covers erroring
  struct-return callbacks and recovery in hot loops.

- `tests/jit/244_j4_ffi_callback_struct_tombstone_loop.lua` calls live and
  retired struct-return callbacks in loops.

- `tests/jit/243_j4_ffi_callback_union_tombstone_loop.lua` calls live and
  retired union-return callbacks in loops.

- `tests/jit/242_j4_ffi_callback_union_error_loop.lua` covers erroring
  union-return callbacks and recovery in hot loops.

- `tests/jit/241_j4_ffi_callback_union_loop.lua` calls union-return callbacks in
  hot loops and checks receiver replacement.

- `tests/jit/240_j4_ffi_callback_packed_return_loop.lua` calls packed-return
  callbacks in hot loops, including errors and recovery.

- `tests/jit/239_j4_ffi_callback_set_error_loop.lua` replaces a receiver with
  an erroring one, then recovers in a hot loop.

- `tests/jit/238_j4_ffi_callback_errno_set_loop.lua` combines errno writes with
  receiver replacement in a hot loop.

- `tests/jit/237_j4_ffi_callback_set_toggle.lua` alternates between two
  receivers during a hot loop.

- `tests/jit/236_j4_ffi_callback_set_chain.lua` chains receiver replacements
  across hot loop invocations.

- `tests/jit/235_j4_ffi_callback_errno_loop.lua` writes `ffi.errno` from a
  callback in a hot loop and checks the last value.

- `tests/jit/234_j4_ffi_callback_error_then_tombstone.lua` covers an erroring
  callback loop followed by retirement.

- `tests/jit/233_j4_ffi_callback_direct_args.lua` verifies direct packed
  callbacks receive Lua table/cdata arguments unchanged in hot loops.

- `tests/jit/232_j4_ffi_callback_tombstone_loop.lua` calls live and retired
  callbacks in loops with JIT enabled.

- `tests/jit/231_j4_ffi_callback_set_loop.lua` replaces a callback receiver
  from inside the callback and runs the new receiver in a hot loop.

- `tests/jit/230_j4_ffi_callback_recursion_loop.lua` runs recursive packed
  callbacks in hot loops and checks error containment.

- `tests/jit/229_j4_ffi_callback_loop_error.lua` covers callback errors inside
  hot loops and recovery with `set`.

- `tests/jit/228_j4_ffi_packed_callback_loop.lua` calls a direct packed callback
  in hot loops with JIT enabled, including errno and `set`.

- `tests/jit/227_j4_ffi_trace_calls.lua` runs scalar C calls (0/1/2 args,
  int/double/pointer-free) in hot loops with JIT enabled.

- `tests/ffi/655_ffi_errno_getcwd.lua` verifies ERANGE from a too-small getcwd
  buffer and clean errno after a successful call.

- `tests/ffi/654_ffi_errno_fflush.lua` verifies ENOSPC from `fflush` on
  `/dev/full` and retention across a later `fclose`.


## [0.330.0] — 2026-12-15

### Fixed

- C-invoked Lua callbacks now run on the Lua thread that made the C call
  (preserving coroutine context) instead of always returning to the state
  that created the callback.

- Direct packed-callback scalar returns are now narrowed to the declared C
  width/signedness (including `_Bool` normalization and 4-byte float
  rounding) instead of leaking the full Lua integer/`double` value.

- The direct packed-callback path now marks the invocation active, so
  `cb:free()` inside it is rejected consistently instead of retiring the
  callback mid-call.

- Freeing a callback from inside its own invocation now reports
  `ffi: cannot free callback while it is running` instead of freeing the
  active closure and later reading freed metadata (ASAN use-after-free).

- Directly calling any freed `ffi.callback` now reports
  `ffi: callback is already freed`; previously scalar-argument callbacks
  dereferenced a freed closure and crashed.

- Calling a freed packed-argument callback directly from Lua now reports
  `ffi: callback is already freed` instead of dereferencing a cleared
  closure descriptor.

- Packed-return callbacks with one scalar and more than one packed argument
  are now rejected instead of silently returning a zeroed aggregate; the
  two-argument mixed and all-packed trampolines remain supported.


### Changed

- `doc/ffi.md` documents that `ffi.errno(n)` writes inside a Lua callback
  are visible to the surrounding C caller.

- `cb:free()` now retires a callback instead of releasing its closure
  immediately: Lua use reports `already freed`, while C code that retained
  the function pointer gets a zero-returning tombstone until GC.

- Packed-argument callbacks with scalar returns can now be called directly
  from Lua; libffi cannot describe those arguments, so the Lua receiver is
  invoked directly with the arguments unchanged.

- `doc/ffi.md` now describes aggregate callback returns accurately: structs
  and unions of matching kind/size are supported, incompatible results are
  zeroed and reported through `ffi.callback_error()`.


### Tests

- `tests/ffi/653_ffi_errno_enospc.lua` verifies buffered fwrite and ENOSPC on
  fclose of `/dev/full`.

- `tests/ffi/652_ffi_errno_fread.lua` verifies errno across `fopen`/`fread`/
  `fclose` on `/dev/null`.

- `tests/ffi/651_ffi_errno_fclose.lua` verifies errno across successful
  `fopen`/`fclose` calls.

- `tests/ffi/650_ffi_errno_fopen.lua` verifies failed `fopen` returns NULL
  and exposes ENOENT.

- `tests/ffi/649_ffi_errno_strerror.lua` verifies errno preservation across
  `strerror` calls.

- `tests/ffi/648_ffi_errno_bsearch_error.lua` verifies errno written before a
  bsearch comparator error remains and the error is reported.

- `tests/ffi/647_ffi_errno_bsearch_hit.lua` verifies a successful bsearch and
  comparator errno visibility.

- `tests/ffi/646_ffi_errno_bsearch.lua` verifies errno written by a bsearch
  comparator is visible after the search.

- `tests/ffi/645_ffi_errno_qsort_error.lua` verifies errno written before a
  comparator error remains visible.

- `tests/ffi/644_ffi_errno_qsort.lua` verifies errno written by a qsort
  comparator is visible after the sort.

- `tests/ffi/643_ffi_errno_vararg.lua` verifies errno preservation across a
  variadic `snprintf` call.

- `tests/ffi/642_ffi_errno_range.lua` covers negative strtol saturation and
  strtod overflow setting ERANGE.

- `tests/ffi/641_ffi_errno_strtol.lua` verifies `ERANGE` from overflowing
  `strtol` and clean errno on a valid conversion.

- `tests/ffi/640_ffi_errno_open.lua` verifies `ENOENT` from a failing `open`
  is visible through `ffi.errno`.

- `tests/ffi/639_ffi_errno_libc_more.lua` verifies errno across `strlen`,
  `malloc` and `free`.

- `tests/ffi/638_ffi_errno_libc.lua` verifies errno preservation across libc
  calls and subsequent setter/reset behavior.

- `tests/ffi/637_ffi_errno_after_direct.lua` verifies setter returns the errno
  written by direct packed callbacks.

- `tests/ffi/636_ffi_errno_after_c.lua` verifies setter returns the errno
  observed after C calls and reset behavior.

- `tests/ffi/635_ffi_callback_errno_return.lua` covers old/new errno values
  inside callbacks and setter return propagation.

- `tests/ffi/634_ffi_errno_return_trunc.lua` combines previous-value returns
  with 32-bit truncation and negative values.

- `tests/ffi/633_ffi_errno_return.lua` verifies `ffi.errno(new)` returns the
  previous value and failed setters preserve state.

- `tests/ffi/632_ffi_errno_nonnumber.lua` covers string/boolean rejection by
  `ffi.errno` while preserving the current value.

- `tests/ffi/631_ffi_errno_aggregate.lua` verifies array/struct/union/pointer
  cdata rejection by `ffi.errno` while preserving the previous value.

- `tests/ffi/630_ffi_errno_cdata_types.lua` covers bool/double/unsigned/long
  long cdata setters and pointer rejection.

- `tests/ffi/629_ffi_errno_cdata.lua` covers cdata setters, `nil` as getter,
  table rejection and callback cdata errno.

- `tests/ffi/628_ffi_errno_args.lua` covers `ffi.errno` float conversion,
  invalid argument rejection and callback truncation.

- `tests/ffi/627_ffi_callback_errno_trunc.lua` covers 32-bit truncation of
  callback errno values, including INT_MIN/INT_MAX.

- `tests/ffi/626_ffi_callback_errno_values.lua` covers negative, zero, small
  and large errno values written by callbacks.

- `tests/ffi/625_ffi_packed_direct_errno_coroutine.lua` covers errno from
  direct packed callbacks invoked by coroutines.

- `tests/ffi/624_ffi_packed_direct_errno_set.lua` verifies `cb:set` updates
  errno writes on the direct packed path.

- `tests/ffi/623_ffi_packed_direct_errno.lua` covers errno after direct packed
  callback calls, preservation and errors.

- `tests/ffi/622_ffi_callback_nested_errno.lua` verifies errno written by a
  nested callback and outer overwrite after an inner error.

- `tests/ffi/621_ffi_mixed_return_errno.lua` covers errno from mixed
  callbacks returning packed structs, errors and retirement.

- `tests/ffi/620_ffi_mixed_callback_errno.lua` covers errno from mixed packed/
  scalar callbacks, error containment and later retirement.

- `tests/ffi/619_ffi_packed_return_errno.lua` covers errno from callbacks
  returning packed structs, including erroring callbacks and tombstones.

- `tests/ffi/618_ffi_packed_callback_errno.lua` verifies errno written by
  packed callbacks, erroring callbacks and tombstones.

- `tests/ffi/617_ffi_callback_errno_coroutine.lua` verifies callback errno
  propagation when the C call comes from a coroutine.

- `tests/ffi/616_ffi_callback_errno_outer.lua` covers outer/callback errno
  interaction, helper resets and erroring callbacks.

- `tests/ffi/615_ffi_callback_errno.lua` verifies `ffi.errno` set inside a
  Lua callback is visible to the surrounding C function.

- `tests/ffi/614_ffi_packed_after_c_error.lua` covers direct packed callbacks
  after a failed C call in a coroutine.

- `tests/ffi/613_ffi_callback_after_c_error.lua` verifies a failed C call in a
  coroutine does not poison later callback context.

- `tests/ffi/612_ffi_callback_nested_c_context.lua` verifies nested C calls
  preserve coroutine context and that the main thread reports the non-
  coroutine yield error.

- `tests/ffi/611_ffi_callback_c_in_coroutine.lua` calls a C-stored Lua
  callback from coroutines and the main thread, including after `set`.

- `tests/ffi/610_ffi_callback_yield_from_c.lua` covers a yield inside a
  C-invoked callback; the receiver now runs on the calling coroutine, so the
  error is "yield across a C-call boundary".

- `tests/ffi/609_ffi_packed_callback_yield.lua` covers yielding inside a
  direct packed callback: contained C-boundary error, recovery and cleanup.

- `tests/ffi/608_ffi_packed_callback_coroutine.lua` calls a direct packed
  callback from plain, yielding and nested coroutines.

- `tests/ffi/607_ffi_callback_tombstone_aggregate.lua` covers union/struct/
  int64/double tombstones and Lua rejection.

- `tests/ffi/606_ffi_packed_direct_activity_balance.lua` performs 1000 direct
  packed calls and verifies the callback is inactive enough to free.

- `tests/ffi/605_ffi_packed_direct_return_64.lua` covers uint64/int64
  extremes and uint32 max on the direct packed path.

- `tests/ffi/604_ffi_packed_direct_return_width2.lua` covers int16/uint16/
  uint8 truncation, int8 sign and int64 preservation.

- `tests/ffi/603_ffi_packed_direct_return_width.lua` covers int32/uint32/
  int8 truncation, bool normalization and float rounding.

- `tests/ffi/602_ffi_packed_direct_return_convert.lua` covers string, float,
  cdata int and nil results on the direct packed return path.

- `tests/ffi/601_ffi_packed_direct_error_active.lua` verifies direct packed
  errors clear activity so the callback can be freed.

- `tests/ffi/600_ffi_packed_direct_free_active.lua` covers reentrant `free`
  rejection, recovery and cleanup on the direct packed path.

- `tests/ffi/599_ffi_callback_tombstone_repeat.lua` calls a retired callback
  1000 times and checks stable zero returns and no error state.

- `tests/ffi/598_ffi_callback_tombstone_error.lua` checks tombstones leave a
  pending callback error untouched and Lua rejection is not an error.

- `tests/ffi/597_ffi_callback_tombstone_scalars.lua` covers int/double/float,
  bool and pointer tombstones after `free`.

- `tests/ffi/596_ffi_callback_tombstone_isolation.lua` verifies retiring one
  callback leaves another working and keeps both tombstones isolated.

- `tests/ffi/595_ffi_callback_tombstone.lua` covers zero-returning scalar,
  packed, struct and pointer tombstones plus Lua rejection.

- `tests/ffi/594_ffi_callback_free_from_c.lua` covers `free()` inside a
  C-invoked callback, error containment, recovery and external free.

- `tests/ffi/593_ffi_callback_recursive_error.lua` covers errors unwinding
  nested callback invocations and later reuse/free.

- `tests/ffi/592_ffi_packed_callback_recursive.lua` covers recursion on the
  direct packed callback path, base cases and cleanup.

- `tests/ffi/591_ffi_callback_recursive.lua` covers recursive callback
  invocations, base cases, cleanup and a fresh callback.

- `tests/ffi/590_ffi_callback_nested_free.lua` covers a nested callback trying
  to free itself, error containment, recovery and later freed-inner calls.

- `tests/ffi/589_ffi_callback_free_reentrant.lua` covers `cb:free` from inside
  the receiver, rejection while active and later use after an external free.

- `tests/ffi/588_ffi_callback_set_reentrant.lua` covers `cb:set` from inside
  the receiver and the next invocation using the new function.

- `tests/ffi/587_ffi_packed_set_release.lua` verifies `set` releases the old
  receiver of a direct packed callback and finalizes captured cdata.

- `tests/ffi/586_ffi_callback_set_release.lua` verifies `cb:set` releases the
  old receiver so its captured cdata can be finalized.

- `tests/ffi/585_ffi_callback_set_stress.lua` replaces a receiver 1000 times,
  checks GC/last receiver and frees the callback.

- `tests/ffi/584_ffi_packed_callback_jit.lua` runs direct packed callbacks in
  hot loops with JIT on/off and after `set`.

- `tests/ffi/583_ffi_callback_set_gc.lua` covers receiver replacement, GC of
  the old receiver and later sets.

- `tests/ffi/582_ffi_callback_set_error.lua` checks that a failed `cb:set`
  preserves the old receiver and later valid sets work.

- `tests/ffi/581_ffi_callback_freed_gc.lua` covers collecting a freed
  callback, post-GC calls and creating a fresh callback.

- `tests/ffi/580_ffi_callback_freed_direct.lua` covers direct calls, `free`
  and `set` after a callback has been freed, plus a new callback.

- `tests/ffi/579_ffi_packed_set_c.lua` verifies `cb:set()` updates both the
  direct and C-invoked receiver, and post-free errors.

- `tests/ffi/578_ffi_packed_direct_recover.lua` covers error reporting and
  recovery after `set` on the direct packed callback path.

- `tests/ffi/577_ffi_packed_direct_set_free.lua` covers `set`/`free` and
  post-free errors on the direct packed callback path.

- `tests/ffi/576_ffi_packed_direct_aggregate.lua` covers struct/pointer returns
  and error zeroing from packed-argument callbacks.

- `tests/ffi/575_ffi_packed_direct_returns.lua` covers double/bool/enum/float
  returns and error containment on the direct packed callback path.

- `tests/ffi/574_ffi_packed_callback_replace.lua` covers replacing a packed
  callback stored by C and restoring the previous one.

- `tests/ffi/573_ffi_packed_direct_limit.lua` covers packed scalar-return
  callbacks invoked via C and the direct-call rejection.

- `tests/ffi/571_ffi_callback_packed_shapes.lua` maps packed-return callback
  shapes: rejected with no/packed-less args, accepted with packed args.

- `tests/ffi/570_ffi_callback_packed.lua` covers packed aggregates passed by
  value/pointer and documents rejection of packed structs returned alone.

- `tests/ffi/569_ffi_callback_large_aggregate.lua` covers 128/256-byte struct
  returns, unions, same-size structs and wrong-kind rejection.

- `tests/ffi/568_ffi_callback_return_sizes.lua` covers 8/16/32/64-byte
  aggregate callback returns and an incompatible size.

- `tests/ffi/567_ffi_callback_upvalues.lua` covers callback closures,
  independent upvalues, updates visible to C and GC with a retained callback.

- `tests/ffi/566_ffi_callback_stored.lua` covers C storing/replacing a Lua
  callback and invoking it across GC.

- `tests/ffi/565_ffi_callback_aggregates.lua` covers ffi.callback struct
  by-value/pointer, array parameters and aggregate errors.

- `tests/ffi/564_ffi_callback_constructor.lua` covers `ffi.callback`
  construction, calls, errors and non-function rejection.

- `tests/ffi/563_ffi_callback_error_values.lua` covers table/nil errors
  (generic string) and string/level-zero errors.

- `tests/ffi/562_ffi_callback_error_gc.lua` verifies pending callback errors
  survive GC and remain reportable/consumable.

- `tests/ffi/561_ffi_callback_nested_error.lua` covers nested callback errors,
  outer continuation and repeated reporting.

- `tests/ffi/560_ffi_callback_error_latest.lua` verifies that the latest
  callback error replaces earlier ones and survives later successful calls.

- `tests/ffi/559_ffi_callback_error_c.lua` covers errors raised by callbacks
  invoked from `qsort`, retention of data and later recovery.

- `tests/ffi/558_ffi_callback_error_report.lua` covers `ffi.callback_error`
  reporting, one-shot consumption and repeated errors.

- `tests/ffi/557_ffi_target_info.lua` covers `ffi.os/arch/abi` flags and
  consuming/clearing `ffi.callback_error()`.

- `tests/ffi/556_ffi_union_punning.lua` covers union reinterpretation for
  float/double bit patterns, little-endian bytes and negative zero.

- `tests/ffi/555_ffi_snprintf_truncate.lua` covers required-length returns,
  truncation, exact fits and zero-size buffers.

- `tests/ffi/554_ffi_vararg_width.lua` covers dynamic width/precision (`*`)
  and `%n` with explicitly cast integer arguments.

- `tests/ffi/553_ffi_vararg_wide.lua` covers `%lld/%llu/%p` and int32 varargs.

- `tests/ffi/552_ffi_vararg_promotions.lua` covers float/bool/string default
  promotions and cdata double varargs.

- `tests/ffi/551_ffi_vararg_ctype.lua` covers vararg ctype identity/istype and
  calls with zero, int and mixed varargs.

- `tests/ffi/550_ffi_function_ctype_identity.lua` distinguishes function and
  pointer ctypes and checks istype/cast identity.

- `tests/ffi/549_ffi_function_type.lua` covers typeof/istype/sizeof for
  function cdata plus casts to pointer syntax.

- `tests/ffi/548_ffi_function_roundtrip.lua` covers function → `void *` →
  function-pointer casts, calls and address stability.

- `tests/ffi/547_ffi_namespace_identity.lua` checks distinct namespaces with
  shared function cdata/addresses and independent lifetimes.

- `tests/ffi/546_ffi_function_identity.lua` covers cached function cdata
  identity, address stability, calls and GC survival.

- `tests/ffi/539_ffi_load_local_global.lua` and `540_ffi_rtld_isolated.lua`
  remove their temporary helper copies/scripts/outputs after running.

- `tests/ffi/545_ffi_tls_coroutines.lua` verifies coroutines on one OS thread
  share the helper TLS value across reads/writes.

- `tests/ffi/544_ffi_global_tls.lua` covers global/namespace TLS reads,
  writes, increments and reset.

- `tests/ffi/543_ffi_global_aggregate.lua` covers array/struct/pointer data
  symbols through a global load, including writes.

- `tests/ffi/542_ffi_global_variable.lua` covers exported data symbols through
  `ffi.C` after a global load, including writes.

- `tests/ffi/541_ffi_load_paths.lua` covers relative, `./`-prefixed and
  absolute `ffi.load` paths plus repeated handles.

- `tests/ffi/540_ffi_rtld_isolated.lua` runs a fresh subprocess to verify
  RTLD_LOCAL isolation and subsequent RTLD_GLOBAL promotion.

- `tests/ffi/539_ffi_load_local_global.lua` covers cdef ordering, local
  namespace access and RTLD_GLOBAL promotion.

- `tests/ffi/538_ffi_global_late_cdef.lua` covers declaring a symbol after a
  global load and resolving it via `ffi.C`/namespace.

- `tests/ffi/537_ffi_global_lifetime.lua` verifies function/global symbols
  survive namespace GC and can be reloaded.

- `tests/ffi/536_ffi_load_global.lua` covers `ffi.load(path, true)` exposing
  symbols through `ffi.C` and repeated global loads.

- `tests/ffi/535_ffi_callback_fnptr_return.lua` covers callbacks returning
  function pointers, array pointers and null pointers.

- `tests/ffi/534_ffi_callback_params.lua` covers array parameters (decayed),
  function-pointer parameters and null void pointers in callbacks.

- `tests/ffi/533_ffi_callback_aggregate_return.lua` covers union/nested struct
  returns and union in/out callbacks.

- `tests/ffi/532_ffi_callback_struct_return.lua` covers callbacks returning
  structs, large structs and structs derived from pointer input.

- `tests/ffi/531_ffi_callback_aggregates.lua` covers struct pointer/by-value,
  union pointer, three-argument and pointer-return callbacks.

- `tests/ffi/530_ffi_callback_cdata.lua` covers int64/pointer/null/double
  callback arguments and cdata returns.

- `tests/ffi/529_ffi_callback_errors.lua` documents that callback errors and
  invalid returns become zero, and checks recovery/negative args.

- `tests/ffi/528_ffi_callback.lua` covers direct ffi.cast callbacks, double/
  two-argument signatures, nested Lua calls and GC survival.

- `tests/ffi/527_ffi_bsearch.lua` covers bsearch hits at first/middle/last,
  missing values and an empty range.

- `tests/ffi/526_ffi_qsort.lua` covers qsort with a Lua comparator across
  unsorted, sorted, reversed and single-element arrays.

- `tests/ffi/525_ffi_string_funcs.lua` covers strcmp/strncmp/strchr/strrchr
  and strlen through libc.

- `tests/ffi/524_ffi_memory_funcs.lua` covers memcpy, memmove overlap, memset
  and memcmp through libc.

- `tests/ffi/523_ffi_calloc_realloc.lua` covers calloc zeroing, writes,
  realloc growth/preservation and frees.

- `tests/ffi/522_ffi_malloc_list.lua` builds and frees a heap linked list via
  `malloc`, including traversal and null tails.

- `tests/ffi/521_ffi_self_pointer.lua` covers self-referential struct pointers,
  linking, traversal, offset and null tails.

- `tests/ffi/520_ffi_nested_fields.lua` covers nested struct/array/pointer
  fields, writes and aliasing.

- `tests/ffi/519_ffi_struct_copy.lua` covers pointer copies, array/element
  assignment, partial copies and independence.

- `tests/ffi/518_ffi_new_struct_init.lua` covers positional/short/too-long
  struct initialization, unions and arrays of structs.

- `tests/ffi/517_ffi_new_errors.lua` covers invalid scalar/array initializers,
  ignored unknown struct fields and valid setup.

- `tests/ffi/516_ffi_offsetof_types.lua` checks offsetof rejection for arrays,
  scalars, pointers and functions plus a valid struct field.

- `tests/ffi/515_ffi_format_float.lua` covers `%f/%.2f/%e/%g` after
  `tonumber` and rejects raw double cdata.

- `tests/ffi/514_ffi_format_int.lua` covers `%d/%i/%x/%o/%u` and `%c`
  rejection for int64 cdata.

- `tests/ffi/513_ffi_format.lua` covers concatenation errors and
  `string.format`/`tostring` for int64/uint64 cdata.

- `tests/ffi/512_ffi_unary.lua` covers negation/wrap on int64/uint64, truthiness
  and double negation promotion.

- `tests/ffi/511_ffi_shift_counts.lua` covers masked shift counts and signed
  arithmetic right shift.

- `tests/ffi/510_ffi_bitwise_types.lua` covers uint64/int32 bitwise operations,
  high-bit shifts and complements.

- `tests/ffi/509_ffi_bitwise.lua` covers and/or/xor, shifts and complement on
  int64 cdata.

- `tests/ffi/508_ffi_arith_overflow.lua` covers int64/uint64 wraparound,
  int32 promotion and negative division truncation.

- `tests/ffi/507_ffi_cdata_arith.lua` covers int64/uint64/double arithmetic and
  pointer difference/offset.

- `tests/ffi/506_ffi_cdata_compare.lua` covers int64/uint64 comparisons with
  numbers and pointer equality/null handling.

- `tests/jit/122_hotloop_zero_persist.lua` verifies a `hotloop=0` Proto stays
  blocked across flush and option changes while new Protos compile.

- `tests/jit/121_hotloop_existing.lua` verifies existing Protos keep their
  old `hotloop` limit while newly loaded ones use the new value.

- `tests/jit/120_hotloop_newproto.lua` checks that `hotloop` applies to
  Protos loaded after the option, including `hotloop=0` suppression.

- `tests/jit/119_version_num.lua` derives the numeric version encoding from
  the semver string and checks copyright consistency.

- `tests/jit/118_features.lua` checks `luar.features` against the actual
  JIT/FFI build and boolean flag types.

- `tests/jit/117_identity.lua` checks `_VERSION`, `luar.version`,
  `jit.version`, `version_num`, os and arch consistency.

- `tests/jit/116_dump_modes.lua` covers `jit.dump` mode strings and unknown
  flags.

- `tests/jit/115_flush_args.lua` covers numeric/negative/function `jit.flush`
  arguments, string rejection and a loop afterwards.

- `tests/jit/114_ir_zero.lua` covers `ir=0` suppressing IR compilation while
  loops stay correct, and re-enabling IR after a flush.

- `tests/jit/113_opt_partial.lua` covers multi-argument `jit.opt.start`
  failures and recovery with a running loop.

- `tests/jit/112_opt_valid.lua` covers accepted `jit.opt.start` hot, unroll,
  code-size, IR and sink options.

- `tests/jit/111_disabled_attach.lua` covers flush callbacks and detach in a
  `JIT=0` build.

- `tests/jit/110_disabled_runtime.lua` covers `jit.status/on/off/flush/opt`
  in a `JIT=0` build.

- `tests/jit/109_attach_types.lua` covers `jit.attach` argument validation,
  nil detach and recovery.

- `tests/jit/108_attach_args.lua` checks the `"flush"` event name, nil
  trace argument, arity and detached/reattached callbacks.

- `tests/jit/107_attach_errors.lua` covers flush callback arity, swallowed
  errors, replacement and detach.

- `tests/jit/106_attach_flush.lua` covers `jit.attach` flush callbacks,
  detach, reattach and unknown-event errors.
- `tests/jit/105_stats_reset.lua` also asserts recompilation after a flush.

- `tests/jit/105_stats_reset.lua` covers `jit.stats` counters, accumulation
  and reset by `jit.flush`.


## [0.329.0] — 2026-12-07

### Performance

- J4: `luar_trace_tget_generic` now uses the array fast path for
  `1 <= key <= asize` when the stored tag is an integer, avoiding the
  hash lookup for dense integer arrays.  `j4/table_int` measures
  **2.05x** over the interpreter; the TGETF float path is unchanged.

## [0.328.1] — 2026-12-07

### Fixed

- CI: relax the `j4/call_leaf_float_arg` threshold from 2.0x to 1.5x and
  remove `j4/table_float_k` from the CALL gate.  The shared CI runner
  measured 1.81x and 1.05x respectively, below the development-host
  thresholds, even though neither inliner fell back.  The benchmark row
  and the 0.328.0 fast path remain; only the CI limits changed.

## [0.328.0] — 2026-12-07

### Performance

- J4: `luar_trace_tgetf_generic` now takes an array fast path: for
  `1 <= key <= asize` it checks the stored tag and reads the double
  directly, falling back to the hash lookup only for keys outside the
  array part.  `t[i]+2.5` improves to ~1.31x; the new
  `j4/table_float_k` row is gated at 1.2x.

## [0.327.0] — 2026-12-07

### JIT

- J4: float table reads combined with float K constants now execute
  natively.  The recorder emits `TGETF` when the known table element is
  float, `ir_floatify` treats `TGETF` as a float producer, and the
  float-K path uses the IR producer type instead of a stale stack tag.
  `t[i] + 2.5`, `- 2.5` and `* 2.5` are covered by `jit/252`.

## [0.326.0] — 2026-12-07

### Fixed

- J4: the float-K path refuses an in-place integer-to-float conversion
  (`x = x + 0.5` when x is a visible integer local).  The `ITOF` would
  have changed the slot's visible type or loop-control state; the trace
  now falls back and the interpreter performs the update.  `jit/251`.

## [0.325.0] — 2026-12-07

### Fixed

- J4: float constants in `ADDK`/`SUBK`/`MULK` now work instead of
  aborting the trace.  An integer source uses `ITOF` followed by
  `FADDI`/`FMULK`; a float source uses the float op directly.  `FMULK`
  is also accepted by the float-consistency pass.  This unlocks natural
  expressions such as `f(i + 0.5, 2.5)`; `jit/250` covers add/sub/mul
  with integer and float sources.

## [0.324.0] — 2026-12-07

### JIT

- J4: two-argument **float** leaves `x+y`, `x-y` and `x*y` (no
  upvalues) are inlined.  Both argument slots are guarded as floats and
  the result uses `FADD`/`FSUB`/`FMUL`.  `jit/249`,
  `j4/call_leaf_float` (3.8x); mixed int/float arguments stay on the
  fallback.

## [0.323.0] — 2026-12-07

### Fixed

- J4: three-argument leaf calls now guard **every** argument slot as an
  integer.  Previously only `a+1` and (for two-argument calls) `a+2` were
  guarded; a third argument changing to float could leave the trace
  reading float payloads as integers.  The trace now exits and the
  interpreter produces the exact result.  `jit/246`.

## [0.322.0] — 2026-12-07

### JIT

- J4: the integer shared product chain `x*k*y*k` folds to
  `(k*k)*(x*y)` with one ULOAD.  Float shared k keeps the fallback for
  exact rounding; overflow, mutation, tag change and GC are covered by
  `jit/245` and `j4/call_leaf_chain2` (5.3x).

## [0.321.0] — 2026-12-07

### JIT

- J4: the two-argument product chain `x*k*y` with one captured numeric
  upvalue is inlined: k loads into the result slot, multiplies x, then
  multiplies y.  Integer and float k both work; `jit/244` and
  `j4/call_leaf_chain` cover overflow, mutation, tag change and GC.

## [0.320.0] — 2026-12-07

### JIT

- J4: the shared integer product form `x*k*(y*k)` folds to
  `(k*k)*(x*y)`, using one ULOAD and three multiplies.  Integer wrap is
  preserved; float shared k keeps the two-load path for exact rounding.
  `jit/242`, `j4/call_leaf_shared_mul` (5.3x).

## [0.319.0] — 2026-12-07

### JIT

- J4: the shared integer three-argument fold now covers all four
  `x*k +/- y*k +/- z` forms, each as `(x +/- y)*k +/- z` with one ULOAD.
  Shared float with subtraction stays on the fallback and keeps exact
  rounding; integer overflow is covered by `jit/239`.

## [0.318.0] — 2026-12-07

### JIT

- J4: the shared integer three-argument form `x*k + y*k + z` is folded to
  `(x+y)*k + z` with one ULOAD.  The two-upvalue inliner now accepts one
  shared upvalue; overflow and closure-restoring fallback are covered by
  `jit/239` and benchmark `j4/call_threearg_shared` (5.6x).

## [0.317.0] — 2026-12-07

### JIT

- J4: the shared integer upvalue forms `x*k + y*k` and `x*k - y*k` are
  folded to `(x +/- y)*k`, saving the duplicate ULOAD.  Integer wrap
  semantics are preserved (including maxinteger/mininteger overflow) and
  a float or otherwise changed k falls back through the closure-restoring
  ULOAD.  `jit/238`, `j4/call_leaf_shared`; measured 5.9x over the
  interpreter.

## [0.316.0] — 2026-12-07

### JIT

- J4: the remaining three-operation product forms `x+y*z*k`, `x-y*z*k`
  and `x*y*z*k` are inlined, completing all 18 three-argument/one-upvalue
  shapes.  The y*z product runs in the result slot and k in a dead
  parameter slot; `jit/234` covers all three, mutation, tag change and GC.

## [0.315.0] — 2026-12-07

### JIT

- J4: the three-argument/one-upvalue matrix also accepts the product-first
  `x*k + y*z` and `x*k - y*z` shapes.  `x*k` uses the result slot, `y*z`
  the dead x slot, then the final add/sub combines them; `jit/232` covers
  both, including k mutation.

## [0.314.0] — 2026-12-07

### JIT

- J4: all nine three-parameter integer leaf shapes built from two chained
  `+`/`-`/`*` operations are inlined, including the precedence/product-
  first forms `x+y*z` and `x-y*z`; `jit/230` runs all nine and checks
  native execution; benchmark `j4/call_threearg`.

## [0.313.0] — 2026-12-07

### JIT

- J4: the three-argument/two-upvalue `x*k + y*c + z` is inlined.  A
  missing `MMBIN` skip in the first prototype caused a per-call CALLEXIT;
  with the parser fixed, `x*k` uses the result slot, `y*c` the dead x
  slot and z is added last.  `jit/233`, `j4/call_threearg_2uv`.

## [0.312.0] — 2026-12-07

### JIT

- J4: three-argument leaves `x*k+y+z`, `x+y*k+z` and `x+y+z*k` with one
  captured integer/float upvalue are inlined; the third computes x+y
  first and uses the dead x slot for k with closure restoration.
  `jit/232`, `j4/call_threearg_upval`.

## [0.311.0] — 2026-12-07

### JIT

- J4: three-argument integer leaves `x+y+z`, `x*y+z` and `x+y-z` are
  inlined; `jit/230`, `j4/call_threearg`.

## [0.310.0] — 2026-12-07

### JIT

- J4: the two-argument/two-upvalue inliner also accepts a shared single
  upvalue (`x*k OP y*k`); `jit/226`.

## [0.309.0] — 2026-12-07

### JIT

- J4: the two-argument/two-upvalue `x*k + y*c` family is inlined,
  including `-` and `*`; `jit/226`.

## [0.308.0] — 2026-12-07

### JIT

- J4: two-argument leaves `x*k+y` and `x+y*k` with one captured upvalue
  are inlined; `jit/226`, `j4/call_leaf_upval2arg`.

## [0.307.0] — 2026-12-07

### JIT

- J4: the affine inliner accepts the reversed order `c OP (x*k)` for
  `+`, `-` and `*`, preserving `c - x*k`; `jit/226`.

## [0.306.0] — 2026-12-07

### JIT

- J4: the two-upvalue affine inliner accepts mixed integer/float pairs;
  `ULOADI` is typed as an integer producer in the float-consistency pass;
  all six mixed combinations execute as traces; `jit/226`.

## [0.305.0] — 2026-12-07

### JIT

- J4: the two-upvalue affine inliner accepts `x*k + c`, `x*k - c` and
  `x*k * c` for integer and float upvalue pairs; `jit/226`.

## [0.304.0] — 2026-12-07

### JIT

- J4: the two-upvalue affine inliner also accepts captured float
  upvalues (`ULOADF`/`FMUL`/`FADD`); `jit/226`,
  `j4/call_leaf_upval2f`.

## [0.303.0] — 2026-12-07

### JIT

- J4: the leaf-call inliner also accepts affine bodies `x*k + c`,
  `x*k - c` and `x*k * c` with two captured numeric upvalues, including
  mixed integer/float pairs.  The first load reuses the function slot;
  after the multiply the argument slot is dead and holds the second
  upvalue, and a failed second load restores the closure into the function
  slot so the interpreter can still perform the original call.  Integer
  uses `MUL`; float uses `FMUL`, and the final `+`/`-`/`*` uses
  `FADD`/`FSUB`/`FMUL` whenever either upvalue is float.  `ULOADI` is
  typed as an integer producer in the float-consistency pass.  Value
  mutation, tag-change fallback and GC are covered by `jit/226`; benchmark
  rows `j4/call_leaf_upval2` and `j4/call_leaf_upval2f`.
- J4: the affine inliner also accepts the reversed operand order
  `c OP (x*k)` for `+`, `-` and `*`, including mixed integer/float
  upvalues.  Subtraction keeps `c - x*k` (not the commuted form).
  `jit/226` covers the three reversed operators plus mutation and tag
  changes.
- J4: all nine three-parameter integer leaf shapes built from two
  chained `+`/`-`/`*` operations are inlined, including the
  precedence/product-first forms `x+y*z` and `x-y*z`; no upvalues or
  extra scratch slots are needed.  `jit/230` covers all nine and native
  trace execution; benchmark row `j4/call_threearg`.
- J4: three-argument leaves `x*k+y+z`, `x+y*k+z` and `x+y+z*k` with one
  captured integer/float upvalue are inlined.  The first two load k into
  the result slot; the third computes x+y first, loads k into the dead x
  slot and restores the closure on failure.  `jit/232` covers the forms,
  mutation, tag change and GC; benchmark row `j4/call_threearg_upval`.
- J4: the three-argument/two-upvalue form `x*k + y*c + z` is inlined too.
  `x*k` uses the result slot, `y*c` the dead x slot, then z is added; a
  failed c load restores the closure.  `jit/233` covers mutation, tag
  change and GC; benchmark row `j4/call_threearg_2uv`.
- J4: two-parameter leaf calls of the form `x*k + y` or `x + y*k` with
  one captured integer/float upvalue are inlined.  The multiply runs in
  the function slot and the other parameter is the final operand, so no
  extra scratch slot is needed; a failed upvalue load leaves the closure
  intact.  `jit/226` covers both forms, mutation, tag change and GC;
  benchmark row `j4/call_leaf_upval2arg`.
- J4: two-parameter, two-upvalue leaves `x*k + y*c`, `x*k - y*c` and
  `x*k * (y*c)` are inlined too, including mixed integer/float upvalues.
  `x*k` runs in the result slot, `y*c` in the dead x slot, and the final
  op combines them; a failed second load restores the closure.  The same
  path also accepts a **shared single upvalue** (`x*k + y*k`, `-`, `*`)
  when both GETUPVALs use the same index.  `jit/226` covers the three
  operators, mutation, tag change and GC.

### Tests

- Skip the J4 bulk FFI tests on hosts without a native JIT target, load
  `libSystem.B.dylib` on macOS, and skip the macOS ARM64 packed-by-value
  case.  Linux coverage is unchanged.

# Changelog

All notable changes to Luar are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/); versions follow semver for
the runtime, while the Lua language surface follows upstream Lua.

## [0.302.1] — 2026-12-07

### Fixed

- Update the compatibility smoke's `luar.version_num`/`jit.version` pins for
  0.302.  The 0.302.0 tag shipped with the old numeric pin, which made the
  compatibility suite fail even though the runtime behaviour was correct.
  No runtime or API change.

## [0.302.0] — 2026-12-07

### JIT

- J4: float-controlled numeric `for` loops are now traced natively instead
  of falling back to J2/the interpreter.  The recorder accepts a uniform
  float control triplet (`limit`/`step`/index) and marks the FORLOOP op;
  the emitter reproduces Lua's exact `floatforloop()` condition
  (`step > 0 ? idx <= limit : limit <= idx`) with SSE comparisons, including
  the unordered/NaN and `idx + step` overflow cases, and the same
  256-iteration safepoint budget as the integer form.  The entry check
  requires the live triplet to still be float, so an integer and a float
  recording of the same pc/base never share code.  Interior side traces
  inherit the float FORLOOP form.  As a consequence, float arithmetic that
  previously needed a table/cdata producer to enter the IR (`s = s + i`
  over a plain accumulator) is emitted as a mixed trace too.  Benchmark
  row `j4/float_for` (~1.4x over the interpreted default, within ~10% of
  the J2 path on the development host; the J4 milestone targets coverage).

- J4: the leaf-call inliner now also accepts a captured **float** upvalue
  (in addition to integer): the new `LUAR_IR_ULOADF` op loads it when the
  current value is a float, and the body runs through the `FADD`/`FSUB`/
  `FMUL` helpers (new `LUAR_IR_FMUL` op) with Lua's mixed numeric
  conversion for the guarded integer argument.  Benchmark row
  `j4/call_leaf_upvalf` (~3.9x over the interpreted default on the
  development host).

- J4: the same inliner now takes bodies of **one or two chained**
  arithmetic ops (`x * k + 3`, `x * k - x`, `k * 2 * x`): GETUPVAL first,
  ops accumulating in the upvalue temp, operands from the parameter, the
  temp and integer constants.  The fallible upvalue load is always emitted
  before any stack write, so every exit stays interpreter-consistent.
  Bodies with two upvalues, a temp computed before the GETUPVAL, branches
  or nested calls stay on the existing fallbacks.

- J4: TFORCSTEP roots now accept **Lua-closure iterators** too, not just C
  functions: the helper runs the callee through the same `luaD_call` the
  interpreter would use (identical yield/error/stack semantics), so a
  generic-for over a Lua iterator keeps its body and loop control native
  around the call.  Benchmark row `j4/tfor_luaiter` (~1.1x over the
  interpreted default on the development host — the iterator call itself
  dominates).

### Performance (interpreter)

- The per-call JIT continuation check is now inline with a two-load
  early-out (`luari_jit_continue_fast`), and the per-backedge run gate
  collapsed from five scattered `Proto` loads to one `luar_hascode` byte.
  Call-heavy interpreted code loses much of the JIT-hook overhead:
  `numeric/fib` 1.12x -> 1.05x and `coroutine/ping_pong` 1.36x -> 1.19x
  versus stock Lua on the development host.

## [0.301.0] — 2026-12-06

### JIT

- J4: a generic-for loop whose `TFORCALL` targets a C-function iterator is
  now a trace root (`LUAR_IR_TFORCSTEP`).  A helper performs the exact
  TFORCALL semantics (slot copies, `savedpc` for error lines, `luaD_call`,
  result slots) plus the TFORLOOP control test at the end of each native
  iteration, so the loop stays native across the call.  Covers C closures
  (`string.gmatch`'s iterator) and light C functions (`next`,
  `ipairsaux`) that are not bulk FFI iterators; the helper re-validates
  the iterator slot on every step and exits at the TFORCALL pc (before any
  call) when it no longer holds a C function or when hooks are active.
  Lua-closure iterators remain interpreted.

- J4: one-parameter Lua closures whose leaf body combines the parameter
  with one captured integer upvalue (`GETUPVAL`; `ADD`/`SUB`/`MUL`;
  `RETURN1`, either operand order) are now inlined into the caller's
  trace.  The new `LUAR_IR_ULOADI` op loads the upvalue through the
  CGUARDed closure on every iteration into the (already dead) function
  slot, writing nothing and exiting at the CALL pc when the current value
  is not an integer.  `GETUPVAL` of a Lua closure no longer emits a
  `TAG_OTHER` guard (which made every such loop fall back): the slot is
  left for the call's CGUARD and the closure is remembered in `known_fn`.

- J4 recorder: arithmetic ops (ADD/SUB/MUL/DIV, ADDI, ADDK..IDIVK) now
  mark their destination slot as trace-written (`seen`), so a later read
  of that slot no longer emits a guard against the slot's stale
  record-time tag.  The stale guard rejected otherwise-valid traces: a
  body temporary can overlap the TFORCALL argument area, which holds the
  iterator closure copy (tag OTHER) at the backedge, and
  `ir_integer_only` rejects traces with an OTHER guard.

### Tests

- `tests/jit/104_status_info.lua` covers `jit.os`/`arch`/`version` and
  status transitions with `jit.off`/`jit.on`.

- `tests/jit/103_opt_errors.lua` covers unknown/invalid `jit.opt.start`
  options, recovery and status stability.

- `tests/jit/102_opt_ir_toggle.lua` covers `ir=0`/`ir=1` transitions,
  hotloop changes and flush-by-function.

- `tests/jit/101_toggle_continuation.lua` covers the continuation fast path
  across `jit.off`, re-enable, flush and repeated call loops.

- `tests/jit/100_toggle_stale_hascode.lua` covers a compiled loop across
  `jit.off`, re-enable, `jit.flush` and repeated sizes, exercising the
  persistent `luar_hascode` gate.

- `tests/ffi/505_ffi_metatype_tostring.lua` covers `__tostring` string/number
  returns and nil/table errors with recovery.

- New `tests/jit/225_tfor_cstep_ir.lua` (C-iterator generic-for roots) and
  `tests/jit/226_inline_upval_ir.lua` (upvalue leaf inlining).
  `tests/jit/56_ir_call_exit.lua` and the `j4/call_exit` benchmark now use
  a two-upvalue callee so they keep covering the non-inlined CALLEXIT
  path.  New benchmark rows: `j4/tfor_gmatch`, `j4/tfor_ipairs` and
  `j4/call_leaf_upval`.

## [0.300.0] — 2026-12-04

### Tests

- `tests/ffi/504_ffi_copy_offsets.lua` covers binary strings, zero length,
  source/destination offsets and size-derived copies.

- `tests/ffi/503_ffi_copy_fill.lua` covers cdata/string copies and fill
  with zero, nonzero and partial lengths.

- `tests/ffi/502_ffi_string_binary.lua` covers explicit/default lengths,
  embedded NULs, pointer offsets and zero-length strings.

- `tests/ffi/501_ffi_tonumber_types.lua` covers tonumber for enum, bool,
  char, null pointers and tables.

- `tests/ffi/500_ffi_tonumber.lua` covers tonumber for int32/uint32/int64,
  float and double cdata.

- `tests/ffi/499_ffi_float_edges.lua` covers NaN, infinities, signed zero,
  float precision and float overflow.

- `tests/ffi/498_ffi_64bit_edges.lua` covers int64 min, uint64 max/wrap,
  out-of-range double normalization and signed wrap.

- `tests/ffi/497_ffi_numeric_edges.lua` covers int64 max, uint64 wrap,
  NaN/inf to int and int8 narrowing.

- `tests/ffi/496_ffi_metatype_newindex.lua` covers `__newindex` fallback for
  unknown keys, direct fields and the missing-member error.

- `tests/ffi/495_ffi_metatype_new_errors.lua` covers `__new` errors and
  nil/number/string returns plus recovery.

- `tests/ffi/494_ffi_metatype_new.lua` covers `__new` arguments, return
  values, bypass by `ffi.new` and repeated construction.

- `tests/ffi/493_ffi_metatype_ctype.lua` covers the ctype returned by
  `ffi.metatype`, istype/sizeof and `ffi.new` compatibility.

- `tests/ffi/492_ffi_metatype_index_function.lua` covers function-valued
  `__index`, direct fields, missing keys and computed values after writes.

- `tests/ffi/491_ffi_metatype_inheritance.lua` covers method lookup through a
  metatype `__index` chain and isolation between base/derived types.

- `tests/ffi/490_ffi_metatype_union.lua` covers union metatype methods,
  constructors, equality, tostring and coexistence with struct metatypes.

- `tests/ffi/489_ffi_metatype_errors.lua` covers metatype rejection for
  scalars/arrays/pointers, non-table metatables and duplicate assignment.

- `tests/ffi/488_ffi_metatype_operators.lua` covers metatype `__add`, `__sub`,
  `__lt`, `__le` and `__call`.

- `tests/ffi/487_ffi_metatype_methods.lua` covers metatype methods, `__new`,
  `__tostring` and `__eq`.

- `tests/ffi/486_ffi_gc_metatype.lua` covers ffi.gc interacting with a
  metatype `__gc`: override, detach and finalizer access to fields.

- `tests/ffi/485_ffi_gc_c_finalizer.lua` covers C `free` as a finalizer for
  malloc'ed pointers, including replacement, detach and held references.

- `tests/ffi/484_ffi_gc_argument.lua` covers the cdata argument passed to
  finalizers for arrays, structs, pointers and casts.

- `tests/ffi/483_ffi_gc.lua` covers finalizer attach, detach, replacement,
  return value and multiple collected cdata.

- `tests/ffi/482_ffi_typeof_value.lua` covers typeof on scalar/array/struct/
  pointer cdata and rejects non-cdata values.

- `tests/ffi/481_ffi_vla_incomplete.lua` covers VLA sizeof errors without a
  length, alignof, zero/positive lengths and negative rejection.

- `tests/ffi/480_ffi_vla_layout.lua` covers sizeof/alignof for VLA types,
  zero/negative lengths and constructed VLA cdata.

- `tests/ffi/479_ffi_vla_ctype_errors.lua` covers short/oversized VLA
  initializers, zero length, string rejection and cdata elements.

- `tests/ffi/478_ffi_vla_ctype_call.lua` covers VLA constructors with zero
  initialization, table values, broadcast, negative length and one element.

- `tests/ffi/477_ffi_ctype_call.lua` covers calling typeof objects for structs,
  arrays and pointers plus an invalid initializer.

- `tests/ffi/476_ffi_typeof.lua` covers typeof for builtins, arrays, structs,
  typedefs and incomplete types.

- `tests/ffi/475_ffi_istype.lua` covers istype for scalars, arrays, pointers,
  const qualifiers and structs.

- `tests/ffi/474_ffi_bitfield_layout.lua` covers bitfield tuples across
  fields, byte boundaries, packed structs and unions.

- `tests/ffi/473_ffi_layout_errors.lua` covers function/incomplete layouts,
  missing offsetof fields and bitfield offset/width triples.

- `tests/ffi/472_ffi_layout_attributes.lua` covers packed, aligned and union
  layouts plus packed array stride.

- `tests/ffi/471_ffi_alignof.lua` covers alignment of char/int/double,
  pointers and mixed structs.

- `tests/ffi/470_ffi_layout_helpers.lua` covers sizeof/alignof/offsetof for
  structs, arrays, pointers and unknown types.

- `tests/ffi/469_ffi_array_variable_shape.lua` covers exported array type,
  size, indexing, pointer decay and writes.

- `tests/ffi/468_ffi_aggregate_variables.lua` covers exported array, struct and
  pointer variables as live references, including writes in both directions.

- `tests/ffi/467_ffi_variables.lua` covers exported variable reads, writes,
  C-side mutation, constants and repeated updates.

- `tests/ffi/466_ffi_clib_const_types.lua` covers unsigned int, long and
  double exported constants and their interaction with cache eviction.

- `tests/ffi/465_ffi_clib_cache_constants.lua` mixes four constants with a
  function to cover cache eviction in both directions.

- `tests/ffi/464_ffi_c_constant.lua` covers exported integer constants via a
  loaded namespace, repeats and cache interaction with functions.

- `tests/ffi/463_ffi_c_late_cdef.lua` covers a symbol declared after a
  failed lookup, duplicate declarations and later unknown symbols.

- `tests/ffi/462_ffi_c_symbol_cache.lua` covers five libc symbols through the
  small `ffi.C` cache and repeated access after eviction.

- `tests/ffi/461_ffi_load_failure.lua` covers failed/empty library loads,
  repeated failures and later valid namespaces.

- `tests/compat/milestone_300.lua` is a torch-free milestone check: the
  `0.300.0` version identity, the `require("jit")`/`require("jit.util")`
  surfaces, `require("table.new")`/`require("table.clear")`, and the FFI
  availability guard.  It passes both with and without `WITH_FFI=1`.
- Full verification at the tag: **241** core/JIT test files, **483** FFI
  test files, the LuaJIT differential guard **54/54** on both reference
  builds, the 5000-case cdef fuzzer, clean ASan/UBSan, the shared-library
  and C-ABI checks, the official Lua suite 31/31 plus canonical harness,
  and the luatorch suite 1114/1114.

### Documentation

- `doc/milestone-0.300.md` records the runtime state at 0.300: the Lua
  5.5.1 base, the FFI surface, the J1–J4 JIT tiers and `jit.util`, the
  verification matrix and the known limitations.  README status/roadmap
  text and `doc/roadmap.md` point at the milestone, and
  `doc/release-notes-0.300.md` has the release highlights.
- No runtime semantics changed.

## [0.299.0] — 2026-12-04

### Tests

- `tests/ffi/479_ffi_copy.lua` and the `copy_matrix` differential case
  cover `ffi.copy` between arrays, strings and cdata pointers: explicit and
  implicit lengths (the implicit string length includes the trailing NUL),
  copies into interior destinations and disjoint ranges of one buffer
  without any overlapping source/destination ranges, zero-length copies,
  `ffi.sizeof` lengths for typed arrays, and the error paths for
  missing/negative/out-of-bounds lengths, non-cdata sources and
  destinations, scalar cdata and NULL pointers (54/54 with both reference
  LuaJIT builds).

## [0.298.0] — 2026-12-04

### Tests

- `tests/ffi/478_ffi_c_symbols.lua` and the `c_symbols` differential case
  cover `ffi.C`/`ffi.load` symbol behavior: repeated lookups of the same
  function return the same cdata (rawequal), symbol identity survives other
  lookups and a collection cycle, different `ffi.load` namespaces resolve
  the same address but produce distinct cdata wrappers, undeclared and
  declared-but-absent symbols fail with their respective errors, and the
  namespace and its cache recover after a failed lookup (53/53 with both
  reference LuaJIT builds).

## [0.297.0] — 2026-12-04

### Tests

- `tests/ffi/477_ffi_integer_arith.lua` and the `integer_arith`
  differential case cover integer cdata arithmetic: `int64_t`/`uint64_t`
  wraparound for addition, subtraction and multiplication; 32-bit
  `int32_t`/`uint32_t` arithmetic results (64-bit in LuaJIT) and their
  wraparound when narrowed with `ffi.cast`; and division/modulo signs,
  including truncation toward zero and modulo following the dividend's sign
  (52/52 with both reference LuaJIT builds).  Shifts and division by zero
  are excluded as unspecified.

## [0.296.0] — 2026-12-04

### Tests

- `tests/ffi/476_ffi_layout_matrix.lua` and the `layout_matrix`
  differential case pin a `sizeof`/`alignof`/`offsetof` matrix: scalar
  types, fixed arrays and array typedefs, nested structs and unions (also
  nested in arrays and in each other), packed structs declared with
  `__attribute__((packed))` and `#pragma pack`, and pointer/function-pointer
  types.  Flexible array members are deliberately excluded
  (51/51 with both reference LuaJIT builds).

## [0.295.0] — 2026-12-04

### Tests

- `tests/ffi/475_ffi_metatype_ctor_gc.lua` and the `metatype_ctor_gc`
  differential case cover metatype `__new` constructors (forwarded
  arguments, defaults for missing arguments, the `CType` object and error
  propagation) and the default metatype `__gc` finalizer: one run per object
  after two explicit `collectgarbage("collect")` passes, no finalization
  while an object is live, and no double finalization after release
  (50/50 with both reference LuaJIT builds).

## [0.294.0] — 2026-12-04

### Tests

- `tests/ffi/474_ffi_errno_contract.lua` and the `errno_contract`
  differential case cover `ffi.errno(new)` returning the previous value while
  installing the new one, errno preserved across a successful C call and
  across a failed argument-conversion `pcall`, and clearing with
  `ffi.errno(0)` returning the previous value (49/49 with both reference
  LuaJIT builds).

## [0.293.0] — 2026-12-04

### Tests

- `tests/ffi/473_ffi_compare_extra.lua` and the `compare_extra`
  differential case cover `int64_t`/`uint64_t` cdata comparisons against
  integral Lua numbers (equality, ordering, negative values and values above
  32 bits), enum cdata comparisons with integers and other enums (including
  a negative enumerator), and pointer equality/ordering/differences within
  one array plus NULL and const-qualified comparisons (48/48 with both
  reference LuaJIT builds).

## [0.292.0] — 2026-12-04

### Tests

- `tests/ffi/472_ffi_extern_globals.lua`, the `extern_globals` differential
  case and new probes in `tests/ffi/helper.c`/`tests/diff-ffi/helper.c` cover
  `cdef extern` scalar, double, character-array and integer-array data
  symbols: reads and writes through the namespace, write-back checked from C,
  array-global `sizeof`/ctype and address identity, and `ffi.C` data access
  and write through `optind` (47/47 with both reference LuaJIT builds).

## [0.291.0] — 2026-12-04

### Tests

- `tests/ffi/471_ffi_layout_anon.lua` and the `layout_anon` differential case
  cover anonymous union/struct members, nested arrays, packed bitfields
  (unsigned, signed and zero-width), and flexible-array-member
  `sizeof`/`offsetof` values; the unit test also pins that Luar exposes a
  flexible member as a zero-length array (46/46 with both reference LuaJIT
  builds).

## [0.290.0] — 2026-12-04

### Tests

- `tests/ffi/470_ffi_vararg_shapes.lua` and the `variadic_shapes`
  differential case cover `snprintf`-style variadic calls with zero to four
  arguments: `int`, `long long` and `unsigned long long` casts, cast and
  promoted doubles, string and pointer arguments (array, cast pointer,
  interior pointer), `%c`, repeated calls, NUL-terminated buffer tails, and
  truncation for buffer sizes 0, 1, 4 and 7 plus the exact-fit size (45/45
  with both reference LuaJIT builds).

## [0.289.0] — 2026-12-04

### Tests

- `tests/ffi/469_ffi_callback_casts.lua` and the `callback_casts`
  differential case cover Lua functions cast to C function-pointer ctypes:
  zero to three scalar arguments, integer and double returns, `const char *`,
  `int *` and `void *` arguments (including NULL, interior pointers and
  write-back), repeated calls, implicit Lua-function conversion at a C call
  site, and C-function-pointer identity through `void *` round-trips (44/44
  with both reference LuaJIT builds).

## [0.288.0] — 2026-12-04

### Tests

- `tests/ffi/468_ffi_string_copy_edges.lua` and the `string_copy_edges`
  differential case cover `ffi.copy`'s implicit string length (including the
  terminating NUL), `ffi.fill`'s default zero byte, zero-length copy/fill
  no-ops, zero-length `ffi.string` on interior pointers, a size-0 array,
  explicit cdata copies, and the non-cdata and missing-length error paths
  (43/43 with both reference LuaJIT builds).

## [0.287.0] — 2026-12-04

### Tests

- `tests/ffi/467_ffi_new_convert.lua` and the `new_convert` differential case
  cover `ffi.new` scalar conversion for `bool` (zero/nonzero and cdata-vs-Lua
  boolean equality), fixed-width integer narrowing and wrap-around,
  floating-point-to-integer truncation, `int64_t` values, table and
  positional initializers (missing elements, bool arrays, nested arrays,
  structs), and the conversion error paths (42/42 with both reference LuaJIT
  builds).

## [0.286.0] — 2026-12-04

### Tests

- `tests/ffi/466_ffi_cast_typeof.lua` and the `cast_typeof` differential case
  cover `ffi.typeof` idempotence for ctypes and cdata (including array and
  struct cdata), `ffi.cast` with ctype and type-name forms, pointer/`intptr_t`
  round-trips, `ffi.istype` with both forms, and the invalid-type and missing
  value error paths (41/41 with both reference LuaJIT builds).

## [0.285.0] — 2026-12-04

### Tests

- `tests/ffi/465_ffi_metatype_ops.lua` and the `metatype_ops` differential
  case cover struct metatype `__eq`/`__lt`/`__le`/`__len`/`__concat`/
  `__tostring`, the derived `~=`/`>`/`>=` operators, non-cdata comparison
  operands, and the invalid-type/non-table metatable error paths (40/40 with
  both reference LuaJIT builds).

## [0.284.0] — 2026-12-04

### Tests

- `tests/ffi/464_ffi_load_global.lua` and the `load_global` differential case
  cover `ffi.load` with the `global` flag true and false, symbol calls through
  each namespace and `ffi.C`, namespace identity, and the missing-library and
  non-string-library error paths (39/39 with both reference LuaJIT builds).

## [0.283.0] — 2026-12-04

### Tests

- `tests/ffi/463_ffi_gc.lua` and the `ffi_gc` differential case cover finalizer
  replacement, clearing with nil, re-arming, cdata identity and the
  struct-value/table error paths (38/38 with LuaJIT).

## [0.282.0] — 2026-12-04

### Tests

- `tests/ffi/462_platform.lua` covers `ffi.os`/`ffi.arch`, every ABI flag,
  `ffi.NULL` identity, the previous-value `ffi.errno` contract, an unknown
  ABI flag and the default namespace; the existing `platform` differential
  case keeps the os/arch/ABI shape aligned with LuaJIT.

## [0.281.0] — 2026-12-04

### Fixed

- `jit.opt.start` validates option names and values instead of silently
  ignoring typos: unknown names and malformed values raise, LuaJIT options
  that Luar does not act on are accepted and recorded, and the Luar
  extensions `ir=0`/`hotloop=0` stay valid.  The `jit_opt` differential case
  compares the shared acceptance matrix with LuaJIT (37/37).

## [0.280.0] — 2026-12-04

### Fixed

- `ffi.offsetof` now returns `nil` for a member that does not exist, as
  LuaJIT does, instead of raising an error; a missing member in a dotted path
  also yields `nil`, while incomplete/unknown struct types still raise.
  `ffi/03_layout`, `ffi/117_offsetof_bitfields`,
  `ffi/179_runtime_offsetof_path` and the `cdef_layout` differential case
  cover the new behaviour.

## [0.279.0] — 2026-12-04

### Fixed

- Large `ffi` calls (> 8 arguments) now anchor their argument arrays as Lua
  userdata instead of `malloc`, so a conversion error longjmp cannot leak
  the arrays and the GC reclaims them with the stack.

### Tests

- `tests/ffi/460_ffi_c_missing_symbol.lua` covers failed `ffi.C` lookups,
  repeated failures and later valid symbols/function pointers.

- `tests/ffi/459_cdef_partial.lua` documents that declarations before a
  later error in one `ffi.cdef` chunk remain installed and usable.

- `tests/ffi/458_cdef_recovery.lua` verifies that functions, structs and
  typedefs remain usable after rejected declarations and repeated errors.

- `tests/ffi/457_cdef_unsupported.lua` covers diagnostics for `__int128`,
  `_Complex`, `_Atomic` and `long double` declarations.

- `tests/ffi/456_cdef_long_double.lua` covers rejection diagnostics for
  `long double` in parameters, returns, typedefs, fields and globals.

- `tests/ffi/455_ffi_call_errno16.lua` checks errno survival on the
  16-argument heap path, including invalid-call and repeat cases.

- `tests/ffi/454_ffi_scalar_cache_args.lua` covers one-argument scalar-cache
  conversions for int8/int64/uint32/double and recovery after an error.

- `tests/ffi/453_ffi_call_cdata_args.lua` covers int64/uint64/bool/int8
  cdata arguments at the 8/9/16-argument call boundaries.

- `tests/ffi/452_ffi_call_size_fuzz.lua` fuzzes 8/9/16-argument sums, zero
  calls and error recovery across the stack/heap boundary.

- `tests/ffi/451_ffi_call_null_pointer.lua` covers nil/ffi.NULL pointer
  conversion on both stack and heap call paths.

- `tests/ffi/450_ffi_call_mixed16.lua` covers sixteen-argument mixed calls
  with Lua/cdata/pointer strings, repeats and conversion-error recovery.

- `tests/ffi/449_ffi_call_struct_stack.lua` covers eight-argument struct
  returns on the stack path, repeats and recovery after a conversion error.

- `tests/ffi/448_ffi_call_heap_recovery.lua` repeats failed/successful
  16-argument struct-return calls with periodic GC.

- `tests/ffi/447_ffi_call_struct_heap.lua` covers 9/16-argument heap calls
  returning structs, repeats and recovery after a conversion error.

- `tests/ffi/446_ffi_call_size_boundaries.lua` covers zero-, eight-, nine-
  and sixteen-argument fixed calls and repeated large calls.

- `tests/ffi/445_ffi_call_errno.lua` checks that callee `errno` survives
  both stack and heap argument-array call paths.

- `tests/ffi/444_ffi_call_mixed_heap.lua` covers nine-argument mixed calls
  on the heap path, including cdata/pointer strings and repeats.

- `tests/ffi/443_ffi_vararg_cache.lua` alternates five vararg signatures on
  one function, covering cache reuse and eviction without stale `ffi_cif`.

- `tests/ffi/442_ffi_call_mixed_boundary.lua` covers mixed int/double/string
  eight-argument calls, including cdata and pointer strings.

- `tests/ffi/441_ffi_call_fixed_boundary.lua` covers fixed 8/9-argument
  calls and 8-double calls across the stack/heap argument-array boundary.

- `tests/ffi/440_ffi_call_vararg_boundary.lua` exercises the 8/9/11-argument
  vararg boundary, Lua-number-to-double promotion and truncated snprintf
  results.
- `tests/compat/jit_util.lua` and `tests/compat/jit_args.lua` now handle
  `JIT=0` builds, restoring the `linux (JIT=0)` CI job.
- the `diff-ffi` guard stays portable across LuaJIT releases: `enum_ops`
  keeps Lua 5.1 syntax, `enum_sign` drops a version-dependent 32-bit cast,
  and the packed by-value calls stay in `ffi/406_packed_by_value`.
- the changelog sections 0.263–0.278 are restored from their tag snapshots
  and release notes.

## [0.278.0] — 2026-12-03

### Highlights

- **`jit.on` / `jit.off`** accept no argument or a function; other values
  (`true`, numbers, tables) now raise an error instead of being ignored.
- **`jit.flush`** accepts no argument, a number or a function; strings and
  booleans now raise an error instead of being silently ignored.
- A function argument is accepted for LuaJIT call compatibility, but Luar
  applies the toggle/flush globally — it does not scope the operation to one
  function.  `doc/compatibility.md` says so in both rows.
- New `jit_args` differential case compares the acceptance matrix with LuaJIT
  (**36/36**) and `tests/compat/jit_args.lua` pins the errors, the global
  toggle and the restored state.

Full details: [doc/release-notes-0.278.md](doc/release-notes-0.278.md)

## [0.277.0] — 2026-12-03

### Highlights

- **`jit.util.funcbc(f, pc)`** returns the raw Lua 5.5 bytecode word for a
  0-based instruction index, followed by a `0` machine-code placeholder
  (LuaJIT's second value is an mcode address, which Luar does not expose).
  Out-of-range indices return no values, and C functions are rejected, as in
  LuaJIT.
- **`jit.util.funcuvname(f, slot)`** returns the 0-based upvalue name; a
  missing slot returns no values, and C functions are rejected.
- The `jit_util` differential case now compares these shapes (return counts,
  first/second value types, upvalue names) and still matches LuaJIT 35/35;
  `tests/compat/jit_util.lua` covers the values, the zero-value cases and the
  error paths.
- `doc/compatibility.md` lists `funcbc`/`funcuvname` in the partial
  `jit.util` row.

Full details: [doc/release-notes-0.277.md](doc/release-notes-0.277.md)

## [0.276.0] — 2026-12-03

### Highlights

- **`jit.util` exists**, both as `require("jit.util")` (a separate table, as
  in LuaJIT) and as the `jit.util` field:
  - `traceinfo(tr)` returns a table with `nins`, `nk`, `link`, `linktype`
    (`"loop"`) and `nexit` from the recorded trace snapshot; an invalid trace
    number returns no values, matching LuaJIT.
  - `funcinfo(f, pc?)` returns `func`, `params`, `bytecodes`, `gcconsts`,
    `nconsts`, `upvalues`, `currentline`, `isvararg`, `children`, `source`,
    `loc`, `linedefined`, `lastlinedefined` and `stackslots` for Lua
    functions; C functions return `addr`, `upvalues` and `ffid` (Luar has no
    fast-function ids, so `ffid` is 0).
- A new `jit_util` differential case compares the table shape against LuaJIT
  (**35/35**), and `tests/compat/jit_util.lua` covers the fields, the
  separate `require` table, invalid traces and the error paths.
- `doc/compatibility.md` marks `jit.util.*` as partial instead of missing.

Full details: [doc/release-notes-0.276.md](doc/release-notes-0.276.md)

## [0.275.0] — 2026-12-03

### Highlights

- **Signed enum arrays trace again.**  The cdata array intrinsics now
  sign-extend according to the enum's C signedness instead of forcing the
  unsigned 32-bit view; signed enums no longer fall back to the interpreter.
  Stores through the same path convert with the enum's flag, so filling a
  signed enum array with -1, 0xffffffff, 7 or -8 stores the correct wrapped
  value.
- `ffi/407_enum_signedness` now checks a hot signed-enum sum (intrinsic hit
  counter and value), and the fill path for the edge values, comparing the
  JIT result with the interpreter for each.
- `doc/ffi.md` documents the intrinsic sign/zero extension rule.
- No user-visible semantics change: this is the performance path for the
  signed enum behaviour introduced in 0.273.

Full details: [doc/release-notes-0.275.md](doc/release-notes-0.275.md)

## [0.274.0] — 2026-12-03

### Highlights

- **Differential guard at 34 cases.**  New cases compare enum comparisons,
  arithmetic, struct fields, bitfields, callbacks and varargs; `ffi.new`
  initializer tables (sequences, explicit keys, nested arrays, struct fields,
  VLA initialisers and the overflow error); and cdata scalars in the variadic
  part (enum, bool, float, int64/uint64).  The existing bitfield case now also
  checks out-of-range truncation.  Every case is identical to LuaJIT.
- **Actionable packed error.**  Rejecting a packed aggregate with floating
  members by value now ends with “must be passed by pointer” instead of only
  the field-offset mismatch; `ffi/406_packed_by_value` asserts the hint.
- No runtime semantics changed in this release; the previous enum signedness
  rule and the FFI fast paths are unchanged.

Full details: [doc/release-notes-0.274.md](doc/release-notes-0.274.md)

## [0.273.0] — 2026-12-03

### Highlights

- **Enums now choose their underlying signedness like C does.**  An enum with
  a negative enumerator is signed; an enum whose enumerators are all
  non-negative is unsigned (the C23/GCC rule LuaJIT follows).  Previously
  every enum went through the unsigned 32-bit path: a signed enum holding -1
  printed as -1 but `tonumber`, casts and arithmetic saw 4294967295 — three
  different answers for the same value.
- The rule is applied in the parser and used by conversions, `tonumber`,
  casts, arithmetic, struct fields and array elements; J4 cdata loads trace
  only unsigned enums and fall back to the interpreter for signed ones.
- New `enum_sign` differential case compares negative, high-bit and cast
  shapes with LuaJIT (**31/31**), and `ffi/407_enum_signedness` covers a
  signed enum returned from C, signed arrays and the J4 fallback.  The
  existing J2/J4 enum tests use an unsigned enum (the case the intrinsic
  supports).
- `doc/ffi.md` describes the real rule.

Full details: [doc/release-notes-0.273.md](doc/release-notes-0.273.md)

## [0.272.0] — 2026-12-03

### Highlights

- **The "packed struct by value crashes" limitation was a test bug.**  The
  earlier differential case declared the packed struct without the
  `#pragma pack` used by the C helper, so the two layouts disagreed and the
  call was undefined behaviour — for LuaJIT as much as for Luar.  With the
  matching pragma, integer-only packed aggregates by value work in both
  runtimes.
- New `packed_by_value` differential case covers `struct { char c; int i; }`
  and `struct { char a; short b; int c; }` by value, including mutation
  checks: **30/30 cases identical to LuaJIT**.
- Packed aggregates containing floating members are rejected with a clear
  layout error instead of crashing (`ffi/406_packed_by_value`); LuaJIT
  accepts some of those shapes, so they are documented as pass-by-pointer
  only.
- `doc/compatibility.md` and `doc/ffi.md` now state the real matrix: integer
  packed by value is supported when the cdef pragma matches the callee, and
  floating packed members are the actual limitation.

Full details: [doc/release-notes-0.272.md](doc/release-notes-0.272.md)

## [0.271.0] — 2026-12-03

### Highlights

- **Four variadic `ffi_cif` shapes per function type.**  The single-entry
  cache from 0.269 now holds four shapes and replaces them round-robin.
  Alternating `snprintf`/`printf` formats no longer pay a fresh
  `ffi_prep_cif_var` on every switch: ~953 ns down to ~822 ns per call in
  the local alternating run.  Shapes needing temporary aggregate types keep
  the uncached path.
- `ffi/404_vararg_cif_cache` now alternates two shapes fifty times (checking
  the formatted text each time) on top of the A/B/A and replacement cases,
  and `bench/bench.lua` gains `j4/ffi_vararg_alternating`.
- Everything from 0.270 remains: the constant cache, the direct scalar call
  matrix, the heap fix and the variadic fast path.

Full details: [doc/release-notes-0.271.md](doc/release-notes-0.271.md)

## [0.270.0] — 2026-12-03

### Highlights

- **Constant cache.**  Integer enum values and `#define` constants share the
  four-slot per-library cache with function symbols, so repeated
  `ffi.C.CONST` reads skip the declaration-table lookup: ~160 ns down to
  ~66 ns in the local A/B run.
- **Leaner cdata indexing.**  `__index`/`__newindex` no longer revalidate the
  cdata userdata (the metamethod is installed on that userdata's own
  metatable) or look up the FFI state, and integer array indices take a
  direct conversion path.
- `ffi/405_c_const_cache` covers constants alone, alternating constants and a
  function through the same four slots, repeated function identity, and the
  missing-declaration error; `libc_scalar` compares enum constants against
  LuaJIT (29/29).
- Everything from 0.269 remains: the variadic `ffi_cif` cache, the direct
  scalar call matrix, float parsing and the pointer fixes.

Full details: [doc/release-notes-0.270.md](doc/release-notes-0.270.md)

## [0.269.0] — 2026-12-03

### Highlights

- **Variadic `ffi_cif` cache.**  Each function type remembers the last
  variadic argument shape; when every argument type is a static libffi
  descriptor (integers, floats, pointers and strings), repeated
  `snprintf`/`printf`-style calls skip `ffi_prep_cif_var`.  A different shape
  replaces the entry, and shapes needing temporary aggregate types keep the
  uncached path.
- `ffi/404_vararg_cif_cache` switches shapes A/B/A and then replaces the
  cache eight times on one `snprintf`, checking the formatted text and the
  return value every time.
- `bench/bench.lua` gains `j4/ffi_vararg_snprintf`; the cache removes roughly
  8-10% of a mixed variadic call in the local A/B run.
- Everything from 0.268 remains: float32 and string-parsing direct calls,
  the pointer-form matrix, the heap-corruption fix and the `ffi.C` cache.

Full details: [doc/release-notes-0.269.md](doc/release-notes-0.269.md)

## [0.268.0] — 2026-12-03

### Highlights

- **`float` arguments and returns** (`sqrtf`, `fabsf` and user functions like
  `float f(float, float)`) now bypass libffi on x86-64, using exact-width
  `float` prototypes and the cached scalar signature.
- **String parsing** (`strtod`, `strtol`, `strtoll`) runs directly too: the
  two-pointer `strtod` shape and the pointer/pointer/int `strtol`/`strtoll`
  shape were added to the matrix.
- Lua strings passed as `const char *` and character-like cdata pointers stay
  on the fast conversion path; aggregate, variadic and unusual shapes keep
  the libffi path.
- `ffi/403_fast_scalar_calls` covers the new forms, and `libc_scalar` keeps
  29/29 parity with LuaJIT.
- Everything from 0.267 remains: the pointer-form matrix, the heap-corruption
  fix, the four-slot `ffi.C` cache and the direct 0-3 argument calls.

Full details: [doc/release-notes-0.268.md](doc/release-notes-0.268.md)

## [0.267.0] — 2026-12-03

### Highlights

- **More shapes bypass libffi on x86-64.**  The interpreter now calls the
  three-argument pointer forms (`memset`, `memcpy`, `strncpy`, `read`,
  `write`), mixed `double`+`int` (`ldexp`), pointer+int (`access`) and Lua
  strings passed as `const char *` directly.  Aggregates, variadics, mixed
  shapes and other ABIs keep the libffi path.
- **Heap-corruption fix.**  A cdata pointer argument was converted to the
  address of the inline value instead of its stored pointer (`v.p`), so a
  call like `memset(ptr, ...)` wrote over the cdata userdata.  ASan caught it
  immediately; the pointer and aggregate cases are now split and the full
  ASan/UBSan suite passes.
- `ffi/403_fast_scalar_calls` covers the new shapes (including a `pipe`
  round-trip through `write`/`read`) and `libc_scalar` keeps 29/29 parity
  with LuaJIT.
- Everything from 0.266 remains: direct 0-2 argument scalar calls, the
  four-slot `ffi.C` cache and the `ffi.C` fast path.

Full details: [doc/release-notes-0.267.md](doc/release-notes-0.267.md)

## [0.266.0] — 2026-12-03

### Highlights

- **Direct scalar calls on x86-64.**  The interpreter now calls 0-3 argument
  prototypes with integer, double or pointer arguments and a scalar return
  directly, instead of entering libffi.  Aggregates, variadics, mixed shapes
  and other ABIs keep the libffi path.  A hoisted interpreted call drops from
  ~200 ns to **~73 ns**; `ffi.C.NAME` lookups drop to ~130 ns (from ~235 ns).
- **Leaner `__call`.**  The cdata `__call` metamethod no longer revalidates
  the cdata userdata and reuses the state cached in the cdata; numeric and
  boolean arguments skip the generic conversion machinery, with boolean
  arguments keeping the truthiness rule (`0.5` is true, matching
  `ffi_convert`).
- **New parity guard.**  `tests/diff-ffi/cases/libc_scalar.lua` compares
  `abs`/`labs`/`sqrt`/`pow`/`fma`/`strlen`/`strcmp`/`strncmp`/`memcmp`/
  `atoi`/`atof`/`getpid`/`srand`/`rand` against LuaJIT: 29/29 cases match.
- Everything from 0.265 remains: the four-slot `ffi.C` symbol cache and the
  scalar fast path.

Full details: [doc/release-notes-0.266.md](doc/release-notes-0.266.md)

## [0.265.0] — 2026-12-03

### Highlights

- **Four symbol slots per library.**  `ffi.C` and every `ffi.load` namespace
  cache up to four resolved function cdata objects, so alternating hot
  symbols (`strlen`/`free`, `abs`/`getpid`) stay on the fast path instead of
  falling back to the declaration-table walk on every switch.
- **Scalar calls skip libffi type construction.**  When the fixed scalar
  signature is already cached, the call reuses the cached `ffi_cif` and
  argument/return `ffi_type`s instead of rebuilding them per call.
- Repeated `ffi.C.NAME` reads drop from ~460 ns to ~235 ns in
  `bench/bench.lua`; the new alternating benchmark is ~320 ns per iteration
  (two lookups), and hoisted calls remain ~35 ns inside a J4 loop.
- Everything from 0.264 remains: the single-entry cache became this
  multi-entry version, `abort` trace events, and the FFI array helpers.

Full details: [doc/release-notes-0.265.md](doc/release-notes-0.265.md)

## [0.264.0] — 2026-12-03

### Highlights

- **A per-library last-symbol cache.**  Each `ffi.C`/`ffi.load` namespace
  remembers the last resolved function cdata and its name; the `__index`
  metamethod now returns it directly instead of walking the declaration table
  again.  The metamethod also no longer revalidates the library userdata on
  every access, since it is installed on that userdata's own metatable.
- Repeated `ffi.C.NAME` reads drop from **~460 ns to ~250 ns** in
  `bench/bench.lua`, while a hoisted call remains ~40 ns inside a J4 loop and
  ~200 ns interpreted.  The first lookup of a different symbol still walks
  the table, and the cache is single-entry per library.
- Everything from 0.263 remains: `abort` events for rejected trace
  recordings, `start`/`stop` events, implicit C callbacks and the
  LuaJIT-compatible variadic number promotion.

Full details: [doc/release-notes-0.264.md](doc/release-notes-0.264.md)

## [0.263.0] — 2026-12-03

### Highlights

- **`abort` events for `jit.attach`.**  When a trace snapshot cannot be
  recorded into IR — a rejected recording, or a `TNEW` while the allocator is
  disabled — the trace callback now receives `("abort", trace_number)` through
  the same bounded per-state queue as `start`/`stop`.  Delivery happens at the
  safe points already used by the other events, so a callback may flush or
  disable the JIT while draining.
- `record` still fails explicitly; the remaining recorder abort paths and the
  function/PC arguments are future work recorded in ADR 0005.
- Everything from 0.262 remains: trace `start`/`stop`, implicit C callbacks,
  the LuaJIT-compatible variadic number promotion, and the completed FFI
  array helpers.

Full details: [doc/release-notes-0.263.md](doc/release-notes-0.263.md)

## [0.262.0] — 2026-12-03

### Fixed

- variadic C calls now convert every Lua number to `double`, as LuaJIT does;
  previously a Lua 5.5 integer was passed as `int`, so `snprintf("%.1f", 1)`
  read a garbage double instead of 1.0.  Integer variadic slots now need an
  explicit `ffi.cast`, exactly as on LuaJIT.

### Added

- `jit.attach(fn, "flush")` registers a flush callback and
  `jit.attach(fn, "trace")` now delivers `start` events through a bounded
  queue drained at safe points (next hotloop entry or a `jit` API call);
  callbacks may flush or disable the JIT while draining.  `jit.flush` also
  delivers one `stop` event per released trace.  `record` fails explicitly and
  `abort` is not delivered yet.

- Passing a Lua function where a C function pointer is expected now creates a
  callback for the duration of the call, and `ffi.cast` to a
  function-pointer type returns the callback cdata, matching LuaJIT;
  variadic callback types still fail explicitly.

- Strided cdata-array sources in `ffi.array_fill` convert numeric scalar
  elements (integer/float/boolean) with the same rules as contiguous fills.

- `ffi.array_string` and `ffi.array_cstring` accept a signed `step`,
  sampling strided bytes with the usual default count and reverse-offset
  rules.

- A negative `array_fill` source step defaults the source offset to the
  last element for table/string/cdata arrays, mirroring reverse
  destination fills.

- `ffi.array_fill` accepts an optional signed source `step` for table,
  string and cdata-array sources; the count defaults to the strided source
  capacity and combines with the destination step.

- `ffi.array_fill` accepts an optional signed destination `step`, writing
  strided fills from scalar, string, table and cdata sources; non-unit
  steps default the count to the destination slots or source length, and
  table/data conversions stay atomic.

- Negative-step bulk iterators and materialisers default the offset to the
  last element, so a full reverse traversal needs no explicit offset;
  pointers still require an explicit offset and count.

- `ffi.array_iter`, `ffi.array_values` and `ffi.array_numbers` accept a
  non-zero signed `step`, including reverse iteration; strided loops run in
  the VM fast path and J4 traces read the signed stride from the state.

- `ffi.array_totable` and `ffi.array_number_table` accept a non-zero
  `step`, including negative strides for reverse materialisation, with a
  default count of the remaining strided elements.

- `ffi.array_fill(a, nil [, count [, dst_offset]])` zero-fills the
  destination element bytes, including structs, unions and pointers.

- `ffi.array_cstring(a [, max [, offset]])` extracts the bytes before the
  first NUL from a bounded 1-byte integer array/pointer, never scanning
  past the array.

- `ffi.array_totable`, `ffi.array_iter` and `ffi.array_values` also
  yield pointer-valued elements as pointer cdata (NULL included),
  including callable function pointers.
- `ffi.array_totable`, `ffi.array_iter` and `ffi.array_values` yield
  struct/union and fixed-array elements as cdata references into the
  source array, with the source kept alive by each reference.  `array_numbers` and
  `array_number_table` reject aggregate elements.
- `ffi.array_string(a [, count [, offset]])` extracts a bounded Lua string
  from a 1-byte integer array/pointer, preserving embedded NULs and
  rejecting wider or boolean elements.

### Fixed

- The one-element metatable fast path in strided `ffi.array_fill` now
  honours an explicit `__len`, matching the buffered table path.

- Repeated scalar cdata sources now work with a non-unit destination step
  in `ffi.array_fill`; previously they were rejected as non-array sources.

- A negative source step on a lazy table without `__len` now requires an
  explicit `src_offset` instead of silently starting at key 1.

- Table sources containing cdata scalar values use the same bounded
  integer/float conversions as direct cdata sources in `ffi.array_fill`.

- Repeated cdata scalar sources in `ffi.array_fill` use the same bounded
  integer/float conversion rules as cdata-array sources.

- Integer-to-integer cdata-array fills truncate to the destination width
  and sign-extend signed destinations deterministically, avoiding
  implementation-defined casts.

- Contiguous `ffi.array_fill` cdata-array conversions now use the same
  bounded float-to-integer conversion as strided fills, removing the
  remaining undefined C cast for out-of-range values and NaN.

- Strided `ffi.array_fill` float-to-integer conversions clamp out-of-range
  values and NaN to zero instead of invoking undefined C casts.

- A one-element aggregate table source in `ffi.array_fill` is read once
  even with `__index`; exact-CType cdata copies directly, other values use
  a one-element temporary buffer instead of re-reading the source.

- `ffi.new` positional struct/union initializers cache key 0 when it
  selects the zero-based layout, so `__index` is not consulted twice for
  the first field, including anonymous nested aggregates.

- `ffi.new` array initializers no longer read key 0 twice when it selects
  the zero-based layout; the value is converted directly and the loop
  starts at key 1.

- `ffi.array_fill` validates the destination offset before inferring a
  lazy table's length from `maxlen - offset`, preventing size_t underflow
  when the offset is beyond the array.

- `ffi.array_fill` with an `__index` table, no `__len`, and no explicit
  `count` now fills the destination range instead of treating the table as
  empty; an explicit `__len` (including zero) remains authoritative, and
  pointer destinations require `count`.

- `ffi.array_fill` validates the full destination range
  `(offset + count) * element-size`, not just `count * element-size`, for
  nil, scalar, table and cdata sources.

- `ffi.array_fill` validates element-count multiplication before scalar
  pattern and cdata block fills, rejecting size overflow instead of
  wrapping the byte count.

- An empty table source in `ffi.array_fill` is a no-op returned before the
  temporary buffer and commit, avoiding a zero-length `memmove` from a
  NULL destination.

- `ffi.new` initializers no longer probe `__index` twice for a missing
  key: `lua_geti` already performs the metamethod lookup, and the extra
  `lua_gettable` fallback was removed.  `ffi.array_fill` likewise uses the
  integer fast path for every table element.

- `ffi.array_fill` accepts `__index`-backed tables without a raw sequence
  length when an explicit `count` is given; plain tables still reject a
  short source range.

- `ffi.new` initializers read missing numeric array/struct keys through
  the table's `__index` metamethod when present; metatables without
  `__index` keep the raw integer lookup.

- `ffi.array_fill` reads table sources through normal Lua indexing, so
  `__index` is honoured; plain tables and metatables without `__index`
  keep the fast integer lookup.
- `ffi.array_fill` skips `__len` for an `__index` table when `count` is
  explicit, so lazy tables with an unsupported or expensive length
  metamethod can still be copied.

- `ffi.array_fill` converts table elements into a temporary buffer before
  committing, so a failed conversion no longer leaves a partially written
  destination.

- A zero-length `ffi.array_fill` returns early after validating only the
  destination offset, skipping source type, range, source-offset and NULL
  checks for every source form.

- A zero-length `ffi.array_fill` with repeated scalar or `nil` sources
  ignores `src_offset` along with the element-type/NULL checks.

- `ffi.array_fill` rejects a non-zero `src_offset` for repeated scalar and
  `nil` sources instead of silently ignoring it.

- Zero-length `ffi.array_fill` calls return the destination unchanged
  without requiring a 1-byte destination for string sources or a
  compatible cdata element type.
- Empty ranges (`count == 0`) on NULL pointer sources no longer perform
  pointer arithmetic or dereference: `array_totable`, `array_number_table`,
  `array_iter`, `array_values`, `array_numbers`, `array_string` and
  `array_cstring` return empty results.
- `ffi.array_fill` accepts an explicit string count of `#s + 1`, copying
  the trailing NUL into a 1-byte destination; the default count still
  copies only the string bytes.

- `ffi.array_fill` rejects cdata sources whose struct, union, array or
  pointer element type differs from the destination, even when the sizes
  match; the raw `memmove` path requires the exact same CType.  Object
  pointers and `void *` stay interchangeable, as in C assignment.

### Changed

- JIT hook checks use a per-`Proto` `luar_hascode` byte and an inline
  continuation fast path, reducing call-heavy interpreter overhead.

- Large `ffi` calls anchor their argument arrays in one aligned Lua
  userdata instead of three separate allocations.

- Skip the temporary userdata allocation for strided
  `array_string`/`array_cstring` results up to 256 bytes by using a stack
  buffer, falling back for larger results.

- One-element strided `ffi.array_fill` calls with `nil`, string, number,
  boolean, table (including `__index`), scalar/aggregate cdata or
  cdata-array/pointer sources write the destination directly instead of
  allocating a temporary pattern buffer.

- `ffi.array_fill` copies a one-element aggregate cdata source of the
  exact destination CType directly, including repeated scalar cdata
  sources.

- `ffi.array_fill` detects Lua number/boolean zero sources through the
  public type/value API instead of pushing the value on the Lua stack.

- `ffi.array_fill` copies a one-element table holding an exact-CType
  aggregate cdata directly into the destination, skipping the atomic
  temporary buffer.

- `ffi.array_fill` writes one-element table scalar and pointer values
  directly to the destination for any table source, bypassing the
  temporary atomic buffer; invalid conversions still fail before writing.

- `ffi.array_fill` writes a single scalar element directly to the
  destination instead of allocating and copying a one-element pattern.

- `ffi.array_fill` uses `memset` for a repeated numeric zero or boolean
  `false`, including zero cdata scalars and all-zero struct/union cdata;
  1M `double` zero fills take ~0.35 ms.

- `ffi.new` initializers cache whether the source table has `__index`
  once per array/struct instead of checking the metatable on every missing
  numeric key.

- `ffi.array_fill` converts a repeated number/boolean/cdata scalar once and
  doubles the resulting element pattern in place; 1M `int32_t` fills drop
  from ~6.7 ms to ~0.34 ms and 1M `double` fills from ~4.4 ms to ~0.60 ms
  on this host.

### JIT

- J4 TFOR accepts index-only `ffi.array_iter` loops over `_Bool`, all
  64-bit elements, pointer arrays and struct/union arrays.  Those shapes
  never materialise the element value, so the native step only advances
  the slice-relative index.  Value loops keep their existing
  interpreter/reference paths.

### Tests

- `tests/ffi/439_array_fill_single_bounds.lua` covers boundary offsets,
  zero-count no-ops and pointer offset errors for single fills.
- `tests/ffi/438_array_fill_metatable_errors.lua` covers metatable `__len`
  and `__index` error propagation with atomic destinations.
- `tests/ffi/437_array_string_stack_boundary.lua` covers the 256/257-byte
  stack/heap boundary for strided string extraction.
- `tests/ffi/436_array_string_step_large.lua` covers small/large strided
  string buffers, NUL stops and empty results.
- `tests/ffi/435_array_fill_table_len_default.lua` covers default counts
  for `__len`/plain/lazy table sources in strided fills.
- `tests/ffi/434_array_fill_single_source_step.lua` covers one-element
  fills with non-unit source steps for string/lazy/cdata/pointer sources.
- `tests/ffi/433_array_fill_cdata_single_reverse.lua` covers one-element
  cdata-array/pointer sources with negative destinations and range errors.
- `tests/ffi/432_array_fill_string_single_step.lua` covers one-element
  string sources, trailing NUL, reverse destinations and errors.
- `tests/ffi/431_array_fill_metatable_len_reverse.lua` covers `__len`
  checks in reverse one-element metatable fills.
- `tests/ffi/430_array_fill_metatable_len_single.lua` covers authoritative
  `__len` values in the one-element table fast path.
- `tests/ffi/429_array_fill_single_fast_fuzz.lua` compares randomized
  one-element scalar/array/table/aggregate/metatable fast paths with
  contiguous fills.
- `tests/ffi/428_array_fill_pointer_single_reverse.lua` covers one-element
  pointer sources with negative destination steps and range errors.
- `tests/ffi/427_array_fill_pointer_single_step.lua` covers one-element
  object/void/function pointer sources, offsets and range errors.
- `tests/ffi/426_array_fill_scalar_single_matrix.lua` compares one-element
  scalar cdata sources between contiguous and strided fills for all types.
- `tests/ffi/425_array_fill_aggregate_single_step.lua` covers exact
  aggregate cdata sources, reverse offsets, mismatches and range errors.
- `tests/ffi/424_array_fill_scalar_cdata_single_step.lua` covers scalar
  cdata sources with destination steps, bounds and aggregate fallback.
- `tests/ffi/423_array_fill_cdata_single_step.lua` covers one-element
  cdata-array/pointer sources, conversions and range errors.
- `tests/ffi/422_array_fill_metatable_single_step.lua` covers one-element
  metatable sources for scalar/cdata/aggregate values and atomic errors.
- `tests/ffi/421_array_fill_table_single_step.lua` covers the one-element
  plain-table fast path for scalar/cdata/aggregate values and errors.
- `tests/ffi/420_array_fill_aggregate_step.lua` covers repeated
  struct/union/bool cdata sources with positive/negative destination steps.
- `tests/ffi/419_array_fill_scalar_step.lua` covers repeated cdata scalar
  sources with destination steps, defaults and range errors.
- `tests/ffi/418_array_fill_step_single.lua` covers one-element strided
  scalar/string/struct/nil fills and atomic errors.
- `tests/ffi/417_array_string_pointer_step.lua` covers successful strided
  string/cstring extraction from pointer sources and zero/count errors.
- `tests/ffi/416_array_step_empty.lua` covers empty arrays with reverse
  strides, pointer offset errors and range errors.
- `tests/ffi/415_array_string_step_nul.lua` covers explicit NUL counts,
  strided NUL positions, cstring stopping and pointer errors.
- `tests/ffi/414_array_fill_pointer_step_fuzz.lua` drives randomized
  strided pointer fills with signed steps, offsets and range errors.
- `tests/ffi/413_array_fill_pointer_step.lua` covers strided object/void/
  function pointer sources, offsets, range errors and destination offsets.
- `tests/ffi/412_array_fill_lazy_step_fuzz.lua` drives randomized lazy
  sources with positive/negative destination and source steps.
- `tests/ffi/411_array_fill_lazy_reverse.lua` covers lazy reverse sources
  with explicit/implicit offsets, `__len` and atomic errors.
- `tests/ffi/410_array_fill_lazy_step.lua` covers lazy `__index` table
  sources combined with destination/source steps and authoritative `__len`.
- `tests/ffi/409_array_fill_table_cdata_extremes.lua` checks extreme
  integer cdata values in table fills against direct cdata sources.
- `tests/ffi/408_array_fill_table_cdata_matrix.lua` compares table-provided
  cdata scalars with direct cdata sources across all numeric type pairs.
- `tests/ffi/407_array_fill_table_cdata_bounds.lua` covers cdata scalars
  inside contiguous/strided table sources with overflow/NaN/truncation.
- `tests/ffi/406_array_fill_scalar_bounds.lua` covers bounded repeated
  cdata scalar conversions and aggregate repeats.
- `tests/ffi/405_array_fill_convert_matrix.lua` checks every pair among
  signed/unsigned integers, floats and bool for contiguous/strided parity.
- `tests/ffi/404_array_fill_integer_wrap.lua` covers signed/unsigned width
  truncation, 64-bit narrowing and float/bool conversions.
- `tests/ffi/403_array_fill_contiguous_bounds.lua` covers the same bounds
  and normal conversions on contiguous cdata-array fills.
- `tests/ffi/402_array_fill_float_bounds.lua` covers overflow, NaN and
  in-range truncation for signed/unsigned strided conversions.
- `tests/ffi/401_array_fill_strided_convert.lua` covers integer/float/bool
  conversions and incompatible aggregate errors in strided sources.
- `tests/ffi/400_array_fill_string_cdata_step_fuzz.lua` drives dual
  strides with string/cdata sources and source-range atomic errors.
- `tests/ffi/399_array_fill_reverse_default_offset.lua` covers implicit
  last-element destination offsets for scalar/table/string/cdata fills.
- `tests/ffi/398_array_fill_dual_step_fuzz.lua` drives randomized
  destination/source stride combinations with hole checks and atomic errors.
- `tests/ffi/397_array_string_step_fuzz.lua` drives randomized strided
  string/cstring extraction, reverse defaults, NUL stops and errors.
- `tests/ffi/396_array_string_step.lua` covers strided string/cstring
  extraction, reverse defaults, NUL stopping and pointer errors.
- `tests/ffi/395_array_fill_source_step_fuzz.lua` drives randomized
  table/string/cdata strided sources, reverse defaults and pointer errors.
- `tests/ffi/394_array_fill_source_reverse_offset.lua` covers implicit
  last-element source offsets, pointer errors and combined reverse strides.
- `tests/ffi/393_array_fill_source_step_default.lua` covers default
  strided source counts, negative sources and pointer/scalar errors.
- `tests/ffi/392_array_fill_source_step.lua` covers strided table/string/
  cdata sources, negative source steps, double striding and atomic errors.
- `tests/ffi/391_array_fill_step_fuzz.lua` drives randomized scalar,
  table, nil and string strided fills with positive/negative steps and
  atomic errors.
- `tests/ffi/390_array_fill_step.lua` covers strided scalar/table/string/
  nil fills, negative steps, range errors and atomicity.
- `tests/ffi/389_array_step_ir_fuzz.lua` compares randomized signed-step
  JIT values/iter/numbers and pointer loops against the interpreter.
- `tests/ffi/388_array_step_fuzz.lua` drives deterministic forward/reverse
  strided iter/values/numbers, materialisers and pointer sources.
- `tests/ffi/384_array_step_ir.lua` covers strided J4 traces for
  values/iter/numbers and pointer sources.
- `tests/ffi/387_array_reverse_default_offset.lua` covers the implicit
  last-element offset for arrays and the explicit pointer requirement.
- `tests/ffi/386_array_iter_reverse.lua` covers reverse iter/values/
  numbers, pointer sources, zero-step errors and the signed J4 trace.
- `tests/ffi/385_array_totable_reverse.lua` covers negative strides,
  default/explicit counts, pointer sources and range/zero-step errors.
- `tests/ffi/383_array_iter_step.lua` covers strided iter/values/numbers,
  pointer counts, default strided counts, errors and traced fallback.
- `tests/ffi/382_array_totable_step.lua` covers strided totable/number
  tables, default/explicit counts, pointers and step/range errors.
- `tests/ffi/381_array_fill_single_atomic.lua` covers failing one-element
  aggregate/pointer conversions leaving the destination untouched and
  metatable scalar fills.
- `tests/ffi/380_array_fill_single_fuzz.lua` drives deterministic
  one-element scalar, struct, pointer, metatable and error fills.
- `tests/ffi/379_array_fill_table_aggregate_once.lua` covers one-lookup
  aggregate table values, offsets, exact cdata, temporary conversion and
  atomic errors.
- `tests/ffi/378_array_fill_scalar_aggregate.lua` covers one-element
  struct/union cdata repeats, pointer zero fills and offsets.
- `tests/ffi/377_array_fill_table_single_ptr.lua` covers one-element
  table pointer values (`int *`, `void *`, function pointer), offsets and
  atomic errors.
- `tests/ffi/376_array_fill_table_aggregate.lua` covers struct/union/array
  cdata table values, offsets and mismatched-type atomic errors.
- `tests/ffi/374_array_fill_table_single.lua` and
  `375_array_fill_table_single_all.lua` cover one-element table scalar
  fills, metatables, cdata values, offsets and atomic errors.
- `tests/ffi/373_array_fill_single.lua` covers direct one-element
  int/double/bool fills, struct temp path and atomic conversion errors.
- `tests/ffi/372_nested_base0.lua` covers cached key 0 across one/two-level
  anonymous structs, named fallback, anonymous unions and raw nested
  initializers.
- `tests/ffi/371_init_fuzz.lua` drives deterministic randomized array,
  struct, union, nested and empty-array initializer checks.
- `tests/ffi/370_funcptr_bulk.lua` covers function-pointer arrays in
  `array_iter`/`array_values`/`array_totable`, the index-only J4 trace and
  same-type `array_fill` block copies.
- `tests/ffi/369_array_fill_fuzz.lua` drives deterministic randomized
  scalar, table, lazy-default, offset and atomic-error fills.
- `tests/ffi/368_struct_base0_single.lua` counts `__index` calls for
  struct/union zero-/one-based positional initializers and nested
  anonymous aggregates.
- `tests/ffi/367_init_base0_single.lua` counts `__index` calls for
  zero-/one-based arrays and covers the empty-array base0 error.
- `tests/ffi/366_init_lazy.lua` covers `ffi.new` array, VLA, struct,
  nested-array and raw-table initializers backed by `__index`.
- `tests/ffi/365_array_fill_lazy_offset.lua` covers lazy offset bounds,
  offset-at-end, valid offset fills, pointer counts and atomic nil errors.
- `tests/ffi/364_array_fill_lazy_len_presence.lua` covers explicit
  `__len` zero/two versus an absent `__len`, pointer counts and atomic
  nil errors.
- `tests/ffi/363_array_fill_lazy_default.lua` covers lazy no-length
  defaults, source offsets, empty plain tables, the pointer count error and
  atomic nil errors.
- `tests/ffi/362_array_fill_range.lua` covers destination boundaries at
  `offset + count == length` for scalar, nil, cdata and table sources.
- `tests/ffi/361_array_fill_zero_aggregate.lua` covers zero struct/union
  cdata fills, offsets and nonzero aggregates.
- `tests/ffi/360_array_fill_zero_cdata.lua` covers zero/false cdata
  scalars for int64/uint64/double/bool plus offsets and nonzero values.
- `tests/ffi/359_array_fill_zero_scalar.lua` covers repeated integer,
  float and false zero fills, offsets and nonzero values.
- `tests/ffi/358_array_fill_large.lua` exercises 100k/20k element pattern,
  struct, offset block and same-type fills.
- `tests/ffi/357_array_fill_empty_table.lua` covers empty table sources
  on NULL/array destinations, offsets, `__len` zero and empty cdata.
- `tests/ffi/356_array_fill_lazy_len.lua` covers explicit-count lazy
  tables bypassing `__len`, default-count length use, offsets and atomic
  errors.
- `tests/ffi/332_aggregate_totable.lua` covers struct/union references
  from `array_totable`, offsets, pointer slices, source lifetime,
  mutation through references and numeric rejection.
- `tests/ffi/331_aggregate_iter.lua` covers struct/union references,
  field access, pointer/offset slices, empty ranges, source lifetime and
  the numeric/totable rejections.
- `tests/ffi/352_init_metatable.lua`/`353_init_metatable_edges.lua`
  exercise the cached `__index` decision across arrays, structs and nested
  initializers.
- `tests/ffi/355_index_no_double.lua` counts `__index` calls to prove
  initializer and fill lookups are single-shot.
- `tests/ffi/354_array_fill_lazy.lua` covers lazy `__index` sources with
  count/offset, atomic nil errors and plain-table range rejection.
- `tests/ffi/353_init_metatable_edges.lua` covers metatables without
  `__index`, false values, missing struct fields and nested arrays.
- `tests/ffi/352_init_metatable.lua` covers array, positional/named
  struct, nested-array and zero-based `__index` initializers.
- `tests/ffi/351_array_fill_atomic_offsets.lua` covers `__index`/`__len`
  table sources, metatables without `__index`, offsets, atomic errors and
  short-source rejection.
- `tests/ffi/350_array_fill_pattern_double.lua` covers the doubling path
  for scalar, struct and small/odd ranges plus offsets and bounds.
- `tests/ffi/349_array_fill_scalar_pattern.lua` covers repeated scalar
  pattern fills, offsets, cdata conversion, pointers and count errors.
- `tests/ffi/348_array_fill_atomic.lua` covers failed scalar/struct table
  conversions leaving the destination untouched and successful offset
  fills.
- `tests/ffi/347_array_fill_zero_early.lua` covers the zero-count early
  return across table/string/cdata/scalar/nil sources and the remaining
  non-zero errors.
- `tests/ffi/346_array_fill_zero_soff.lua` covers zero-length scalar/nil
  fills with a non-zero source offset and the non-zero-length rejection.
- `tests/ffi/345_array_fill_source_offset.lua` covers the scalar/nil
  rejection and valid table/string/cdata-array source offsets.
- `tests/ffi/344_array_fill_zero.lua` covers nil zero-fills for double,
  int64, bool, pointers and structs, plus count/offset/NULL errors.
- `tests/ffi/343_array_fill_empty.lua` covers zero-length table, string,
  cdata and scalar fills on NULL destinations and the skipped type checks.
- `tests/ffi/342_array_null_empty.lua` covers zero-length NULL ranges
  across the materialising, iterator and string APIs plus the non-empty
  NULL errors.
- `tests/ffi/341_array_fill_string_nul.lua` covers explicit trailing-NUL
  fills, default prefixes, source offsets, pointers and range errors.
- `tests/ffi/340_array_cstring.lua` covers NUL termination, no-NUL
  ranges, max/offset, pointers and range/type errors.
- `tests/ffi/339_array_fill_void_ptr.lua` covers object-pointer/`void *`
  copies in both directions, `char *`, incompatible `float *`/`int *` and
  same-pointer copies.
- `tests/ffi/338_array_fill_type_check.lua` covers same-size but
  different struct/union/array/pointer element types, plus the same-type
  copy path.
- `tests/ffi/337_funcptr_iter.lua` covers callable function-pointer
  elements in all three bulk APIs, pointers/offsets, NULL entries and
  numeric rejection.
- `tests/ffi/336_nested_array_iter.lua` covers fixed-array elements as
  references in all three bulk APIs, pointers/offsets, mutation through a
  reference and numeric rejection.
- `tests/ffi/335_pointer_index_tfor.lua` covers index-only pointer traces,
  pointer sources, offsets, empty slices and the unchanged value path.
- `tests/ffi/334_pointer_iter.lua` covers pointer elements in
  `array_iter`/`array_values`/`array_totable`, NULL entries, offsets,
  pointer sources and the numeric/function-pointer rejections.
- `tests/ffi/333_aggregate_index_tfor.lua` covers struct/union
  index-only traces, offsets, pointers, empty slices and the unchanged
  reference/value paths.
- `tests/ffi/329_bool_index_tfor.lua` and
  `tests/ffi/330_i64_index_tfor.lua` cover signed/unsigned 64-bit and bool
  index-only traces, offsets, pointers, false values, empty slices and the
  unchanged value loops.
- `tests/ffi/328_array_fill_scalar_cdata.lua` covers repeated `int64_t`,
  `uint64_t` and `double` scalars, conversion into narrower elements,
  offsets and pointer/range errors.
- `tests/ffi/327_array_string.lua` covers full/prefix/offset extraction,
  embedded NULs, signed bytes, pointers and range/type errors.
- `tests/ffi/326_array_fill_aggregate.lua` covers struct, nested-array and
  string table elements in `array_fill`, plus cdata aggregate sources,
  offsets and range errors.
- `tests/ffi/324_array_offsets_jit.lua` drives `array_iter`, `array_values`
  and `array_numbers` offsets through the J4 TFOR fast path, asserting
  that a trace compiles and executes and that the advanced base plus the
  slice-relative index stay correct.

## [0.261.0] — 2026-11-29

### Changed

- J4 TFOR also roots `uint64_t` from `ffi.array_numbers` while values fit
  `lua_Integer`.  Each native step compares the 64-bit value before
  writing; the first value above `math.maxinteger` exits to the
  interpreter, so the fallback remains exact.  `jit/224` covers an
  all-fitting trace and a `2^63` element.

## [0.260.1] — 2026-11-29

### Fixed

- J4 TFOR validates the element width on every trace entry, not just the
  kind.  A trace recorded for `int32_t` can be reused by the same Proto
  for an `int16_t`/`int8_t` array; without the width guard the native step
  would read the recorded width and could corrupt results.  A width
  mismatch now exits safely to the interpreter.  `jit/224` covers an
  int32 -> int16 reuse.

### Tests

- `tests/ffi/320_bulk_fuzz.lua` also drives `array_numbers`/
  `array_values` through the J4 TFOR root for the randomized numeric
  kinds, including signed int64 and the int64 cdata fallback.

## [0.260.0] — 2026-11-29

### Changed

- J4 TFOR also inlines signed `int64_t` values from `ffi.array_numbers`.
  The step loads 8 bytes and writes a Lua integer; 1M-element sums drop
  from 10.23 ms interpreted to 2.51 ms with `ir=1` (~4.1x).  Unsigned
  `uint64_t` values above `math.maxinteger`, bool elements and arbitrary
  iterators stay interpreted.  Covered by `tests/jit/224_tfor_int64_ir.lua`
  (limits, trace counters, unsigned fallback).

## [0.259.0] — 2026-11-29

### Changed

- J4 `TFORNEXT` no longer calls a C helper per element.  The bulk
  iterator state is validated and extracted once per trace entry, cached
  in a stack slot, and the loop reads/advances `ArrayIterState` natively
  for scalar `array_values`/`array_numbers` and index/index+value
  `array_iter`.  Exhaustion, repeat calls, a second `array_values` result
  and index-only `array_iter` are covered by `tests/jit/223_tfor_bulk_ir.lua`.
  On 1M elements `array_values` sums are 11.21 -> 3.37 ms (float32),
  13.72 -> 3.21 ms (double) and 14.27 -> 3.76 ms (int32) versus the
  interpreter (~3.3-4.3x); against the 0.258 helper path it is another
  ~2.2-2.4x.

## [0.258.0] — 2026-11-29

### Added

- `ffi.array_number_table(a [, count])` materialises a numeric cdata array
  or pointer as a Lua table in one C pass, converting 8-byte integers like
  `array_numbers` (unsigned above `math.maxinteger` becomes a float;
  `_Bool` is rejected).  1M `int64_t` builds in ~9.2 ms.
- `ffi.array_totable`, `ffi.array_iter`, `ffi.array_values`,
  `ffi.array_numbers` and `ffi.array_number_table` accept an optional
  zero-based source offset, defaulting to the remaining length.
- `ffi.array_fill(a, src [, count [, dst_offset [, src_offset]]])` copies
  a Lua table, Lua string or numeric cdata array/pointer, or repeats a
  Lua number/boolean or cdata scalar, into a cdata array or pointer in one
  C pass, with
  zero-based destination/source offsets, bytewise string copies and normal
  assignment conversions (including cdata-scalar table values and mixed
  numeric cdata widths).

### JIT

- J4 (`jit.opt.start("ir=1")`) roots a generic-for loop on `OP_TFORLOOP`
  when its `TFORCALL` targets `ffi.array_values`, `ffi.array_iter` or
  `ffi.array_numbers`.  The trace runs the body natively and re-runs the
  validated VM bulk fast path for each next element.  On 1M elements
  `array_values` sums drop from ~11.1 ms interpreted to ~7.6 ms for
  float32/double/int32 (~1.4-1.5x; the `j4/tfor_bulk_sum` row reports
  6.9 versus 11.2 ms).  8-byte and boolean elements and arbitrary
  iterators stay on the interpreter.  Covered by
  `tests/jit/223_tfor_bulk_ir.lua`.

### Tooling

- Add `contrib/luatorch-bulk.patch`, a checked `git apply` patch for the
  consumer-side `Tensor:iter`/`totable` bulk adoption, and the
  `ffi/array_numbers_sum` benchmark (1M int64, ~9.8 ms).
- `tests/consumer/luatorch.lua` covers all scalar dtypes (float32,
  float64, int64, int32, int16, int8, uint8, bool); docs updated.

### Tests

- `tests/ffi/315_array_bulk.lua` and `tests/ffi/320_bulk_fuzz.lua` cover
  `array_number_table` values, prefixes and uint64 conversion.
- `tests/ffi/321_array_fill.lua` covers numeric and cdata-scalar values,
  prefixes, pointers, empty tables and the error paths.

## [0.257.0] — 2026-11-29

### Added

- `ffi.array_numbers(a [, count])` iterates a cdata array/pointer as Lua
  numbers, including 8-byte integers (unsigned `uint64_t` above
  `math.maxinteger` becomes a Lua float, as in `tonumber`; `_Bool` is
  rejected).  On 1M `int64_t` it sums in ~9 ms versus ~463 ms for
  `array_values` plus `tonumber`.  The `OP_TFORCALL` inline path reads
  int64/uint64 values without allocating cdata.

### Tests

- `tests/ffi/315_array_bulk.lua` and `tests/ffi/320_bulk_fuzz.lua` cover
  `array_numbers` across int32/double/float/uint32/int64/uint64.

## [0.256.0] — 2026-11-28

### Tooling

- Add `table/ipairs` and `table/pairs` benchmarks (1M array) to record the
  baseline for future TFOR work.  A direct `OP_TFORCALL` experiment for
  these builtins showed no gain and was reverted.

## [0.251.0] — 2026-11-28

### Added

- `ffi.array_values(a [, count])` iterates a cdata array/pointer yielding
  only the value, for `for v in ...` loops.  It accepts the same
  arrays/pointers and counts as `ffi.array_iter`, applies the same element
  conversions, keeps the source alive and does not stop on a `false`
  element.  On 1M float32 it sums in ~17.6 ms versus ~19.8 ms for the
  index+value iterator.

### Tests

- `tests/ffi/315_array_bulk.lua` covers the value iterator over arrays,
  pointers and booleans, empty ranges, one-result manual calls, exhaustion
  and the pointer-count error.

## [0.250.0] — 2026-11-28

### Changed

- `type` and `tonumber` now inspect the value once and only run the heavier
  cdata check for userdata.  1M `type` calls drop from ~52.3 to ~43.9 ms,
  `tonumber` on numbers from ~40 to ~37 ms, and a luatorch `tensor:iter`/
  `totable` check from ~138.7/144.8 to ~133.7/137.2 ms.

## [0.249.0] — 2026-11-28

### Changed

- `ffi.array_iter` keeps its base/count/index/type/state in one userdata
  upvalue instead of eight separate upvalues.  A 1M-element float32 sum
  drops from ~36.1 to ~19.7 ms (~20 ns/element); `ffi.array_totable` is
  unchanged.

### Tests

- `tests/ffi/315_array_bulk.lua` covers manual iteration, independent
  iterators over the same array and exhaustion in addition to the bulk
  conversions and lifetime checks.

## [0.248.0] — 2026-11-28

### Changed

- When `string.format` is still the base builtin, the FFI wrapper calls the
  formatter directly after its cdata rewrite instead of going through
  `lua_call`/the registry.  The 50,000-call gate workload drops from
  ~35.2 to ~30.7 ms, and argument errors name `format` instead of `?`,
  matching stock Lua.  Cdata formatting and non-builtin overrides are
  unchanged.

## [0.247.0] — 2026-11-28

### Changed

- The FFI `type`/`tonumber` wrappers take a fast path when the globals are
  still the base builtins at install time: `type` skips the original
  `lua_call`, and one-argument `tonumber` handles numbers/strings with
  `lua_stringtonumber`.  Base/extra arguments, cdata and non-builtin
  overrides keep the original path.  1M `type` calls drop from ~84 to
  ~47 ms, `tonumber` numbers/strings from ~109/112 to ~40/49 ms, and a
  luatorch `tensor:iter`/`totable` check from ~175/186 to ~137/144 ms.

### Tests

- `tests/ffi/319_ffi_type_tonumber.lua` covers every standard `type`
  result, cdata/ctype, `tonumber` numbers/strings/bases/errors and numeric
  cdata conversions.

## [0.246.0] — 2026-11-28

### Changed

- Numeric struct/union fields (direct or through a pointer-to-struct) take
  the same VM fast path for non-bitfield bool/enum/1/2/4-byte integer and
  float/double fields.  Bitfields, 8-byte fields, aggregate fields,
  missing members and metatypes keep the regular field path.  An
  interpreted 1M-iteration two-field read/write loop drops from
  ~221/251 ms to ~57/55 ms.

### Tests

- `tests/ffi/318_cdata_fast_field.lua` covers numeric struct/union fields,
  pointer-to-struct fields, bitfield/8-byte/aggregate fallbacks, dynamic
  keys, NULL and missing-member errors and interpreted loop access.

## [0.245.0] — 2026-11-28

### Changed

- Numeric cdata array/pointer writes take a symmetric VM fast path that
  skips the `__newindex` C call for Lua boolean/number assignments to
  `_Bool`, enum, 1/2/4-byte integer and float/double elements.  Cdata
  scalars, strings, `nil`, 8-byte elements, aggregates, metatypes and
  non-cdata userdata keep the regular conversion and error path.
  Interpreted 1M-element integer/double fills drop from ~131/127 ms to
  ~26/25 ms (5x each); the read path is unchanged.

### Tests

- `tests/ffi/317_cdata_fast_write.lua` covers narrow/unsigned/float/
  double/bool/enum conversions, pointers, cdata-scalar and metatype
  fallbacks, bounds/NULL/nil errors and interpreted-loop writes.

## [0.244.0] — 2026-11-28

### Changed

- Numeric cdata array/pointer reads take a VM fast path that skips the
  `__index` C call.  `_Bool`, enum, 1/2/4-byte integer and float/double
  elements are handled directly; 8-byte integers, aggregates, NULL or
  out-of-bounds indexes, metatypes, callback cdata and non-cdata userdata
  keep the regular path, so values and errors are unchanged.  Interpreted
  read loops drop from ~120 ms to ~25/21 ms per 1M elements, and a
  `luatorch` `tensor:iter`/`totable` check drops from ~293 ms to ~182/184 ms.

### Tests

- `tests/ffi/316_cdata_fast_index.lua` covers the fast path across
  narrow/unsigned/float/double/bool/enum elements, pointers, int64 and
  aggregate fallbacks, bounds/NULL errors, metatypes and writes.

### Tooling

- Add the `ffi/array_totable` and `ffi/array_iter_sum` benchmarks for the
  bulk array helpers; they are skipped outside a Luar FFI build.

## [0.243.0] — 2026-11-28

### Added

#### FFI

- `ffi.array_totable(a [, count])` materialises a cdata array or pointer
  as a Lua table in one C pass, and `ffi.array_iter(a [, count])` returns a
  generic-for iterator over the same data.  Bool, enum, 1/2/4-byte integer
  and float/double elements convert like a normal FFI read; 8-byte integers
  keep their cdata scalar; struct, pointer and function elements are
  rejected.  Arrays default to their length, pointers require a count.

#### Tooling

- `make release-check` (`tools/release-check.sh`) verifies every
  current-version site, the release-notes file, the upstream baseline and
  the clean tree before a tag; `--allow-dirty` is for preparing the bump.

### Changed

- `tests/upstream/run.sh` preserves the current `WITH_FFI`/`WITH_JIT`
  stamps instead of rebuilding the tree with defaults.

### Tests

- `tests/ffi/315_array_bulk.lua` covers `ffi.array_totable`/`array_iter`
  over fixed and VLA arrays and pointers, prefixes and empty runs,
  bool/enum/int64 elements, source lifetime across a collection and the
  error paths.
- `tests/consumer/luatorch.lua` materialises a real tensor's float32
  storage with the bulk helpers, in addition to the full layer and direct
  ABI checks.

## [0.242.0] — 2026-11-28

### Added

#### FFI

- Field-level `__attribute__((aligned(n)))` and `__attribute__((packed))`
  control offsets, struct size and alignment (including aligned
  bitfields); `aligned` takes precedence over `packed` in either order.

#### JIT

- J2 covers the cdata struct-field matrix for 8-byte integer
  (`int64_t`/`uint64_t`), narrow integer (`int32_t`/`int16_t`/`int8_t`),
  `_Bool`, enum and float/double fields: fills (`s.f = k|v|V`), in-place
  updates (`s.f = s.f OP k|v|V`), copies (`dst.f = src.f`) and reductions
  (`acc = acc OP s.f`), for register and closure-upvalue structs.
- Field operands may be constants, cdata scalars, Lua numbers/booleans,
  registers or upvalues.  Mixed integer/float and float/double copies
  apply the interpreter's C conversions; narrow signed fields sign-extend;
  integer fills span the full `uint64_t` range; `_Bool` destinations use C
  truth normalization and enum destinations use the unsigned 32-bit view.
- In-place updates cover add/subtract/multiply, the bitwise and shift
  family, and signed/unsigned `//`/`%` (including `IDIVK`/`MODK` and
  zero-divisor behaviour), with the interpreter's width truncation.
  Shapes that cannot be reproduced exactly stay interpreted, preserving
  the original result and errors (for example unsigned cdata subtraction
  into a floating field).
- Upvalue struct destinations and sources are re-resolved on every entry,
  and every fill/update/copy preserves sibling fields.
- J2 now prefers the dedicated native `__index = function (_, k)
  return k * C end` multiplier over the raw-sum tint.  The tint helper
  rejects metatables and used to leave that loop interpreted;
  `object/metatable` drops from 1.81x slower than stock Lua to 0.02x.

#### Tooling

- `make bench-gate` (`bench/gate.sh` plus `bench.lua --gate`) runs a
  curated corpus under stock Lua, Luar and LuaJIT with a fixed
  fresh-process method, applies the documented limits and exits non-zero
  on a missing or regressed benchmark.  A CI job builds the pinned stock
  Lua 5.5.1 and installs LuaJIT before running it.
- `bench/compare.sh` now preserves the current `src/.ffi` and `src/.jit`
  stamps instead of silently rebuilding an FFI tree with `WITH_FFI=0`.

### Tests

- 116 new files under `tests/ffi/` (`197`–`314`) covering the field
  matrix, conversion edges (fractions, non-finite and out-of-range values,
  signed/unsigned boundaries), register/upvalue forms, sibling
  preservation and interpreter fallbacks.
- `tests/consumer/luatorch.lua` now loads the full `luatorch` 0.34 Lua
  layer (with a test-only `bit` shim and a single-return `require`) and
  exercises tensor add/sum, matmul and `nn.Linear` through the FFI, in
  addition to the direct `lt_tensor` C ABI checks.
- `tests/ffi/196_j2_i64_update.lua` extended with signed/unsigned
  register/upvalue-array divide/modulo and zero-scalar cases.
- `tests/jit/222_meta_upval_index.lua` covers the pure `__index`
  multiplier on upvalue and register tables, upvalue rebinding, a
  side-effecting metamethod and a replaced metatable.

Verification for this cycle:
`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-fuzz`, `make WITH_FFI=1 test-shared`,
`tests/upstream/run.sh --jobs 4` (31/31 files, canonical PASS),
`make WITH_FFI=1 test-asan`, `make bench-gate` (14/14),
`tools/upstream-check.sh` and `make test-dist`.

## [0.241.0] — 2026-11-24

### Added

- J2 in-place 8-byte cdata updates through an upvalue-array destination
  accept a cdata scalar register/upvalue:
  `U[i] = U[i] +|-|*|&|||~|<<|>> V`.  Runtime helpers validate the scalar
  and array types without dereferencing record-time registers.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/ffi/196_j2_i64_update.lua`.

## [0.240.0] — 2026-11-24

### Added

- J2 in-place 8-byte cdata constant updates work through a closure-upvalue
  array destination: `U[i] = U[i] OP k` for add/subtract/multiply/bitwise
  and masked shifts with int32 K/immediate constants.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/ffi/196_j2_i64_update.lua`.

## [0.239.0] — 2026-11-24

### Added

- J2 in-place 8-byte cdata updates accept a closure-upvalue cdata scalar:
  `a[i] = a[i] +|-|*|&|||~|<<|>> V`.  The scalar is re-resolved each entry;
  int64/uint64 destinations and shifted counts are covered.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/ffi/196_j2_i64_update.lua`.

## [0.238.0] — 2026-11-24

### Added

- J2 in-place 8-byte cdata updates accept IDIVK/MODK integer constants:
  signed and unsigned `a[i] = a[i] // k` and `% k`.  Zero constants use
  the interpreter cdata `INT64_MIN` bit pattern; constants remain int32.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/ffi/196_j2_i64_update.lua`.

## [0.237.0] — 2026-11-24

### Added

- J2 in-place 8-byte cdata updates accept small integer immediate/K
  constants: `a[i] = a[i] +|-|*|&|||~|<<|>> k`.  K scalars are restricted
  to int32; shift counts use the cdata mask-to-six-bits rule.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/ffi/196_j2_i64_update.lua`; the J4 shift baseline now disables
tint, and the older cdata-store test expects the new helper.

## [0.236.0] — 2026-11-24

### Added

- J2 in-place 8-byte cdata updates support signed/unsigned `//` and `%`
  with a cdata scalar.  Signed division truncates toward zero,
  `INT64_MIN / -1` wraps, and a zero divisor uses the interpreter's cdata
  result (`INT64_MIN` bit pattern).

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/ffi/196_j2_i64_update.lua`.

## [0.235.0] — 2026-11-24

### Added

- J2 updates bounded 8-byte integer cdata arrays in place with a cdata
  scalar: `a[i] = a[i] +|-|*|&|||~|<<|>> k`.  int64/uint64 destinations,
  shifted counts masked to six bits, and cdata element temporaries are
  supported.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/196_j2_i64_update.lua`.

## [0.234.0] — 2026-11-24

### Added

- J2 reduces bounded 8-byte integer cdata arrays with signed/unsigned
  `//` and `%` into a cdata accumulator.  Signed division truncates toward
  zero, `INT64_MIN / -1` wraps, and a zero divisor is pre-scanned so the
  run falls back before changing the accumulator.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/195_j2_i64_divmod_sum.lua`.

## [0.233.0] — 2026-11-24

### Added

- J2 reduces bounded 8-byte integer cdata arrays with bitwise AND/OR/XOR
  and logical left/right shifts into a cdata accumulator.  Shift counts
  use the cdata mask-to-six-bits rule; int64/uint64 accumulators,
  strided/descending runs and upvalue arrays are supported.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/194_j2_i64_bitwise_sum.lua`.

## [0.232.0] — 2026-11-24

### Added

- J2 multiplies bounded 8-byte integer cdata arrays into a cdata
  accumulator with wrap-defined raw 64-bit arithmetic.  int64/uint64
  accumulators, strided/descending runs and upvalue arrays are supported.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/ffi/193_j2_i64_sum.lua`.

## [0.231.0] — 2026-11-24

### Added

- J2 reduces bounded `int64_t`/`uint64_t` cdata arrays into a cdata
  accumulator with raw add/subtract.  Register/upvalue arrays, strided and
  descending runs are supported; the accumulator and element temporary
  keep their cdata types.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/193_j2_i64_sum.lua`.

## [0.230.0] — 2026-11-24

### Added

- J2 fills 8-byte integer cdata arrays from an int64/uint64 cdata scalar
  value.  Register and closure-upvalue values/destinations are supported,
  along with strided and descending runs; the value is copied raw.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/192_j2_i64_fill.lua`.

## [0.229.0] — 2026-11-24

### Fixed

- J2 raw 64-bit cdata copies now keep the visible element temporary as a
  scalar cdata with the value inline; the previous owned-payload object
  exposed pointer bits instead of the last element.
- The temporary slot is re-resolved from the current frame base after the
  cdata allocation, so a stack reallocation cannot leave a stale pointer.
- Edge coverage for int64→uint64 destinations, self-copy and
  out-of-bounds fallback.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/ffi/191_j2_i64_copy.lua`.

## [0.228.0] — 2026-11-24

### Added

- J2 raw 64-bit cdata element copies: `dst[i] = src[i]` for
  `int64_t`/`uint64_t` arrays copies 8 bytes directly and exposes a cdata
  element temporary.  Register/upvalue sources and destinations, mixed
  signedness and strided/descending runs are supported.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/191_j2_i64_copy.lua`; `tests/ffi/137_j2_cdata_i64_fill.lua`
now expects the raw copy helper.

## [0.227.0] — 2026-11-24

### Added

- Affine/index table fills support any nonzero integer step, including
  strided and descending loops, for register and closure-upvalue
  destinations.
- Affine fills accept register and upvalue scalars for add/subtract/
  multiply, not only small Proto constants.
- A float scalar promotes the filled values to floats (`i + 2.5`,
  `i * 2.5`, `i - 2.5`) while preserving the interpreter's arithmetic.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  Extended coverage:
`tests/jit/221_table_affine_fill.lua`.

## [0.226.0] — 2026-11-24

### Added

- J2 recognises table affine/index fills directly: `t[i] = i`, `i + k`,
  `i - k` and `i * k`.  The direct matcher runs even when the general
  decoder has not selected a fill, including a closure-upvalue destination
  (`U[i] = i` / `i +/- k` / `i * k`).

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/jit/221_table_affine_fill.lua` and the upvalue identity case in
`tests/jit/220_table_generic_keys.lua`.

## [0.225.0] — 2026-11-24

### Fixed

- Sparse nil-range clears pass the Lua key (not the zero-based loop
  offset) to `luaH_setint`; clearing `t[1000..1200]` no longer misses the
  range start/end.
- Generic table copies, fills and nil clears accept negative/hash integer
  keys, with a separate endpoint helper and a `1 << 22` iteration cap.
- Numeric constant fills through a closure-upvalue destination
  (`U[i] = 7`) use the generic fill path instead of staying interpreted.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/jit/220_table_generic_keys.lua`.

## [0.224.0] — 2026-11-24

### Added

- J2 table element copies handle arbitrary values: strings, tables,
  booleans and nil holes, for register and closure-upvalue destinations
  and sources.  Numeric copies keep the fast pair path; non-numeric or
  sparse runs use `luaH_getint`/`luaH_setint`.
- J2 table fills accept non-numeric constant, register and upvalue values
  (`t[i] = "x"`, `t[i] = true`, `t[i] = obj`, `t[i] = U`), including
  closure-upvalue destinations.  Numeric fills keep the affine helper.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/jit/218_table_value_copy.lua` and
`tests/jit/219_table_value_fill.lua`.

## [0.223.0] — 2026-11-24

### Added

- J2 table arithmetic stores support a closure-upvalue destination:
  `U[i] = src[i] OP k`, `U[i] = a[i] OP b[i]` and
  `U[i] = -src[i]`/`~src[i]`.  The destination slot is refreshed by the
  first interpreted iteration and re-checked on every entry.
- J2 bounded-cdata stores support a closure-upvalue destination for
  copies (`U[i] = src[i]`), scalar/bitwise stores, two-source stores and
  unary `-`/`~` forms.  Rebinding the upvalue or a non-cdata destination
  falls back cleanly.

### Fixed

- J4 `CPSETI`/`CPSETF`/`CPSETI64` pointer-field element writes dispatch to
  the matching `cset_ptr_*` helper.  They previously fell through the
  `CCALL0D` case and called `ccall0_double`, so the fused write always
  failed and exited to the interpreter.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/jit/217_table_upval_arith_store.lua`,
`tests/ffi/189_cdata_upval_dest_store.lua` and
`tests/ffi/190_j4_ptr_field_store.lua`.

## [0.222.1] — 2026-11-24

### Fixed

- J4 re-checks the integer FORLOOP control triplet at IR entry.  A
  float-controlled loop reaching the same pc/base no longer reuses an
  integer trace, which could return a wrong trip count or hang on the
  float payloads.
- A J4 `SLOAD` invalidates the destination's recorded type.  A following
  `ADD`/K-op now guards the live value and honors `__add`/`__mul` instead
  of doing raw integer arithmetic on a table's address bits.
- The same invalidation restores the cdata identity `CGUARD` before field
  reads/writes, so a later struct type with the same USERDATA tag cannot
  reuse an earlier field offset and corrupt an adjacent member.

New tests: `tests/jit/215_j4_forloop_float_reuse.lua`,
`tests/jit/216_j4_sload_stale_tag.lua` and
`tests/ffi/188_j4_cdata_cguard_sload.lua`.

## [0.222.0] — 2026-11-24

### Added

- FFI accepts fixed zero-length arrays (`T[0]`) as zero-sized types and
  struct members; `ffi.sizeof`/`ffi.new` report 0 and indexing is
  bounds-checked.
- FFI accepts a C99 flexible array member `T[]` as the final struct member,
  modeled as a zero-length array so the struct size excludes the payload;
  standalone `T[]` remains an incomplete variable-length type.
- J2 nil-range clears handle sparse tables: array slots are cleared
  directly and hash entries outside the array part are removed through
  `luaH_setint`, preserving unrelated keys.
- J2 table copies and nil clears support a closure-upvalue destination
  (`U[i] = src[i]`, `U[i] = nil`), re-resolved from the closure each entry.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/186_zero_length_arrays.lua`,
`tests/ffi/187_flexible_array_members.lua`,
`tests/jit/213_table_nil_sparse.lua` and
`tests/jit/214_table_upval_store.lua`.

## [0.221.0] — 2026-11-24

### Added

- J2 cdata scalar stores accept a closure-upvalue scalar
  (`a[i] = b[i] OP upvalue`), re-resolved on every entry, so rebinding it
  or changing an integer value is observed.
- J2 cdata stores accept a closure-upvalue source array for scalar,
  two-source, unary and copy forms (`a[i] = U[i]`, `a[i] = U[i] + V[i]`,
  `a[i] = -U[i]`, `a[i] = U[i] OP k`).  Mixed register/upvalue sources are
  supported.
- Scalar and copy stores distinguish register, immediate, constant and
  upvalue encodings; a GETTABLE destination may alias the upvalue-load
  temporary because it is reloaded next iteration.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/184_j2_cdata_upval_scalar.lua` and
`tests/ffi/185_j2_cdata_upval_source.lua`.

## [0.220.0] — 2026-11-24

### Added

- J2 runs two-source cdata bitwise stores
  `a[i] = b[i] &|~|<<|>> c[i]` over bounded integer arrays, including
  in-place destinations.  Negative shift counts reverse and 64 or more
  yields zero.
- J2 runs scaled cdata bitwise stores `a[i] = b[i] &|~|<<|>> k` with
  constant, immediate and register scalars.
- J2 runs cdata unary stores `a[i] = -b[i]` and `a[i] = ~b[i]`, with
  separate element/result temporaries and in-place, descending and strided
  ranges.

### Fixed

- J4 integer-key table reads initialize their result before
  `luaH_getint`; a miss now exits to `__index` instead of reusing the
  previous lookup's element when the same trace reads a missing key.
- J4 string-key reads and the float/table/bool/string field helpers do the
  same before `luaH_getstr`, fixing the corresponding stale-value miss.
- J4 always guards a dynamic `GETTABLE` key as an integer at the read
  point.  A record-time check was bypassable when an earlier boolean or
  string producer had already marked the key slot seen; the side helper
  could reinterpret the payload as an integer (`t[1.5]` or a boolean key
  reading `t[1]`).
- J4 no longer folds a mutable integer upvalue into a `CCALL2FF` argument.
  The record-time value froze `fmodf(k, 2.0)` calls after `k` changed; the
  live upvalue is read and converted instead.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/180_j2_cdata_bitwise_pair.lua`,
`tests/ffi/181_j2_cdata_bitwise_scalar.lua`,
`tests/ffi/182_j2_cdata_unary_store.lua`,
`tests/jit/209_j4_tgeti_miss.lua`,
`tests/jit/210_j4_tgetk_miss.lua`,
`tests/jit/211_j4_tget_key_type.lua`,
`tests/jit/212_j4_tget_key_guard.lua` and
`tests/ffi/183_j4_ccall2ff_upvalue.lua`.

## [0.219.0] — 2026-11-24

### Added

- J2 runs raw-table unary element stores `dst[i] = -src[i]` and
  `dst[i] = ~src[i]`; bitwise not requires integer elements.
- J2 runs two-source raw-table stores `dst[i] = a[i] OP b[i]` for
  add/subtract/multiply/divide/floor-divide/modulo, including in-place
  destinations and separate element/result registers.
- J2 runs raw-table bitwise stores: `dst[i] = src[i] &|~|<<|>> k` and
  `dst[i] = a[i] OP b[i]`, with constant, register, immediate and upvalue
  scalars.  Negative shift counts reverse; 64 or more yields zero; float
  operands stay interpreted.
- The runtime `ffi.offsetof` accepts dotted and indexed member designators
  (`i.b`, `a[1].x`) with the same bitfield result form as direct fields.

### Fixed

- J4 no longer passes a string/float/bool `SETTABLE` key to its
  integer-key TSET helper; such keys fall back instead of inserting a
  bogus integer key when a metatable is present.
- J4 constant integer `SETFIELD` values keep all 64 bits; the TSETKK IR
  path no longer rounds values above 2^53 through a double.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/179_runtime_offsetof_path.lua`,
`tests/jit/203_table_unary_store.lua`,
`tests/jit/204_table_pair_store.lua`,
`tests/jit/205_table_bitwise_store.lua`,
`tests/jit/206_table_pair_bitwise.lua`,
`tests/jit/207_j4_string_key.lua` and
`tests/jit/208_j4_tsetkk_i64.lua`.

## [0.218.0] — 2026-11-24

### Added

- J2 copies raw table array elements with `dst[i] = src[i]`, including
  in-place copies, destination growth and upvalue sources.
- J2 runs raw-table floor-division and modulo stores
  `dst[i] = src[i] // k` / `% k` with constant, register and upvalue
  scalars.  An integer zero divisor declines before any store so the
  interpreter raises the exact error; a float source follows the
  non-raising float path.
- J2 runs two-array floor-division and modulo reductions
  `s = s +|- a[i] // b[i]` / `% b[i]` over raw tables and bounded cdata
  arrays, with Lua's floor rules, integer wrap and float promotion.
- J2 clears an existing raw-table array range with `t[i] = nil` in one
  pass.  Partial, descending and strided ranges are supported; hash keys
  and entries outside the run are untouched, and metatables or runs past
  the array part fall back.
- `ffi.cdef` joins adjacent string literals in `sizeof`, so
  `sizeof("a" "bc")` is valid in static assertions, enums and array
  bounds.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/177_sizeof_adjacent.lua`,
`tests/ffi/178_j2_cdata_pair_idiv.lua`,
`tests/jit/199_table_copy_store.lua`,
`tests/jit/200_table_idiv_store.lua`,
`tests/jit/201_pair_idiv.lua` and
`tests/jit/202_table_nil_store.lua`.

## [0.217.0] — 2026-11-24

### Added

- `ffi.cdef` constant expressions accept dotted and indexed `offsetof`
  member designators, including nested struct/union paths and array
  elements (`offsetof(S, i.b)`, `offsetof(S, a[1].x)`).  Unknown paths and
  a final bitfield remain clear errors.
- `ffi.cdef` evaluates `sizeof("literal")`.  Escapes are decoded before
  the trailing NUL is counted, so static assertions, enum values and array
  sizes can use string-literal sizes.
- J2 runs subtract dot-product and subtract two-array division reductions
  (`s = s - a[i] * b[i]`, `s = s - a[i] / b[i]`) over raw tables and
  bounded cdata arrays.  `product - s` is a different expression and is
  rejected.
- J2 runs raw-table element stores `dst[i] = src[i] +|-|*|/ k` with
  constant, register and closure-upvalue scalars, including `ADDI`
  immediates, in-place stores, destination growth and descending or
  strided runs.

### Fixed

- J4 constant-string-key field stores now honor `__newindex` for an absent
  field instead of calling `luaH_set` raw.  Existing raw fields still
  bypass the handler, as in the interpreter.
- J4's `ADDI`/`FADDI` choice now emits an operand-subtype guard.  The old
  trace returned a float for an integer add or reinterpreted a double
  payload as an integer when the same Proto was entered with the other
  flavour.
- J4 rejects a constant `RK(C)` value in `OP_SETTABLE` instead of using
  the constant-table index as a stack slot.  A hot `t[i] = nil` therefore
  deletes the key instead of writing an unrelated local.
- J4's integer analyzer tracks table/string/boolean field reads and
  rejects table, string, userdata and boolean operands in raw integer
  arithmetic.  Table-valued fields and `__add`/`__sub` metatables on
  strings or userdata now call the metamethod instead of treating the
  value as an integer.
- The raw-table scaled store grows the destination to the run's maximum
  key, so descending runs do not write past a freshly grown array.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and `tools/upstream-check.sh`
are green.  New coverage: `tests/ffi/174_nested_offsetof.lua`,
`tests/ffi/175_sizeof_string.lua`,
`tests/ffi/176_j2_cdata_pair_sub.lua`, `tests/jit/193_pair_sub.lua`,
`tests/jit/194_table_scaled_store.lua`,
`tests/jit/195_j4_setfield_newindex.lua`,
`tests/jit/196_j4_addi_guard.lua`,
`tests/jit/197_j4_const_store.lua` and
`tests/jit/198_j4_arith_meta.lua`.

## [0.216.0] — 2026-11-24

### Added

- J2 runs weighted reductions over raw Lua tables and bounded cdata arrays
  in both the add and subtract spelling: `s = s +|- a[i] * k` and
  `s = s +|- a[i] / k`.  The scalar may be a numeric constant, a register
  local or a closure upvalue, and is re-resolved on every entry.  Division
  always produces a float, including for two integers and for a zero
  divisor (IEEE inf/NaN, never a Lua error); multiplication keeps Lua's
  integer wrap and float promotion.  The element and product/quotient
  temporaries keep their last bytecode values.
- J2 runs two-array division `s = s + a[i] / b[i]` over raw tables and
  bounded cdata arrays, joining the existing add/subtract/multiply
  reductions.  Division is left-to-right, so only the first read over the
  second is accepted.
- `luar.version_num` now encodes 0.216.0.  The minor component had lagged
  behind the release string.

### Fixed

- The affine raw-table fill intrinsic reused kind 4, the keyed-sum
  encoding.  A hot keyed sum therefore dispatched to the fill helper: it
  ran only the array-shaped prefix of the loop and left the accumulator
  unchanged, so `tests/jit/24`, `151` and `159` failed.  The fill now has
  its own kind, and an unknown intrinsic kind fails closed instead of
  falling through to the keyed sum.
- The three-table sum leaves the intermediate result and the second
  element register at their last bytecode values, and the keyed fill
  leaves the key temporary at the last key, instead of keeping the
  pre-loop value.  The direct keyed/upvalue matchers also reject a
  destination that is the visible loop-control register, which the
  interpreter would overwrite before `FORLOOP`.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan` and `tools/upstream-check.sh` are green.  New
coverage: `tests/jit/188_scaled_div.lua`,
`tests/jit/189_tint_kind_collision.lua`,
`tests/jit/190_scaled_sub.lua`, `tests/jit/191_pair_div.lua`,
`tests/ffi/171_j2_cdata_scaled.lua`,
`tests/ffi/172_j2_cdata_scaled_sub.lua`,
`tests/ffi/173_j2_cdata_pair_div.lua` and
`tests/jit/192_tint_writeback.lua`.

## [0.215.0] — 2026-11-23

### Fixed

- J4 (`jit.opt.start("ir=1")`) rejects mixed integer/float operand traces
  that it cannot represent faithfully, instead of letting the integer
  emitter reinterpret a double payload.  The FFI-operand shortcut that
  bypassed the post-floatification operand check is gone.  Mixed numeric
  `ADD`/`SUB` traces that are representable now use the runtime conversion
  helpers, which convert the integer operand without rewriting it: a
  source slot may be a visible local or a `FORLOOP` control register, and
  the old in-place `ITOF` insertion could change its value or subtype.
- K constants carry an explicit float tag.  A float `0.0` used with
  `ADDK`/`SUBK`/`MULK` was classified as integer because `0.0 == 0`, so
  the result was computed with the wrong semantics and tagged as an
  integer (`x + 0.0` returned an integer).  Such traces now stay on the
  interpreter/J2 path.  `DIVK` is recognized as always producing a float.
- `table.clear()` resets every cleared node's collision link.  Keys and
  values were reset, but a later insertion at the same main position
  inherited the old `next` offset, so collision walks could lose keys or
  loop forever.  The clear/refill stress case now completes and returns
  every key.

### Performance

- J2 runs `s = s - a[i]` over bounded cdata arrays through its reduction
  helper for 1/2/4-byte integers, 32-bit enums and 4/8-byte floats,
  including negative steps and mixed integer/float accumulators.
- J2 runs `s = s - t[i]` over a raw table array through a C helper, with
  integer/float promotion and negative steps.  Branch bodies keep using
  the generic emitter, whose subtraction behaviour is unchanged.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test` and
`make WITH_FFI=1 test-asan` are green.  New coverage:
`tests/jit/184_j4_mixed_ffi_operands.lua`,
`tests/jit/185_j4_kfloat_zero.lua`, `tests/jit/186_j2_table_sub.lua`,
`tests/ffi/169_j2_cdata_sub.lua` and
`tests/compat/table_clear_hash_chain.lua`.

## [0.214.0] — 2026-11-23

### Added

- `ffi.cdef` evaluates C's conditional operator `?:` in `#if`/`#elif`
  expressions.  It has C's precedence (below `||`), is right-associative,
  and only the selected branch is evaluated, so `#if 1 ? 1 : 1/0` is valid
  while a division by zero in the live branch remains an error.  `&&` and
  `||` now short-circuit in the same way.
- Array sizes and enum values accept the full C constant-expression
  operator set: comparisons, `&&`/`||` and `?:`, with the same lazy
  evaluation rule.  `enum { E = 1 ? 2 : 1/0 }` and
  `char a[(1 < 2) ? 4 : 5]` now parse.  Precedence follows C, and live
  division-by-zero and shift-count errors are unchanged.

### Fixed

- `ffi.cdef`'s `#if` parser no longer consumes the closing parenthesis of an
  enclosing expression after a bare `defined FOO`.  The common
  `#if (defined A || defined B)` form was rejected as unbalanced; the
  parenthesised `defined(A)` form still consumes its own `)` and now reports
  a clear error when it is missing.
- Backslash-newline continuations are spliced before directives, comments
  and declarations are parsed.  Multi-line `#define` bodies, multi-line
  `#if` expressions and `//` comments continued with a trailing backslash
  now behave as in C instead of leaving a backslash in the logical line.

### Performance

- J4 (`jit.opt.start("ir=1")`) compiles a loop that carries an integer
  reduction beside a double reduction, for example `s = s + a[i]` over an
  `int[]` while `x = x + d[i]` over a `double[]`, or the same shape over
  table arrays.  Such traces used to be classified as integer-only or
  rejected at the first integer cdata read, leaving the loop on the
  interpreter.  `j4/ffi_cdata_read` (1M elements, two accumulators) moved
  from 79.2 ms to 14.6 ms on the development host.  Pure-integer and
  pure-float traces keep their previous IR; a dynamic `GETTABLE` whose
  payload is a float is no longer eligible for integer-only emission.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test` and
`make WITH_FFI=1 test-asan` are green.  New coverage:
`tests/ffi/165_preproc_defined_group.lua`,
`tests/ffi/166_preproc_line_continuation.lua`,
`tests/ffi/167_preproc_ternary.lua`,
`tests/ffi/168_const_expr_operators.lua` and
`tests/jit/183_j4_mixed_reduction.lua`.

## [0.213.0] — 2026-11-23

### Fixed

- `ffi.cdef` evaluates `#if`/`#elif` operands with C's
  `intmax_t`/`uintmax_t` rules.  Literal type selection is suffix-aware:
  a hex/octal/binary literal above `INTmax_t` is unsigned
  (`0xffffffffffffffff > 0` is true, not a comparison against -1), a mixed
  signed/unsigned expression compares, divides and takes modulo as
  unsigned, and an unsigned right shift is logical.  Signed decimal
  literals, character constants and the existing shift-count/divide-by-zero
  diagnostics are unchanged.
- `ffi.new` rejects an aggregate or pointer cdata as a single array-element
  initializer.  The old path converted the source cdata's address to the
  element type and broadcast it over the destination, which silently
  produced garbage for `ffi.new("int[3]", other_array)` and copied the
  declared element count out of bounds when the source array was shorter.
  Numeric, boolean and enum scalar cdata still broadcast as documented.
- A bitfield read now has the same Lua-visible type as an ordinary field of
  its declared base type.  `_Bool` bitfields return booleans, 8-byte
  integers return cdata (so an unsigned all-ones field is
  `18446744073709551615`, not the Lua integer -1), and narrower integers and
  enums return Lua numbers.  This also makes union bitfields and bitfields
  at a non-zero bit offset consistent with their non-bitfield peers.
- `jit.off()` no longer consumes a loop's hot state.  Backedges executed
  while tracing was disabled previously reached the threshold and were
  recorded as already seen, so a later `jit.on()` left the loop on the
  interpreter until `jit.flush()`.  Disabled tracing now returns before
  touching the counters and `jit.on()` resumes compilation.

### Performance

- `table.clear()` clears the split array's contiguous value and tag runs
  with two `memset`s instead of a per-slot loop.  The table remains empty,
  capacity is retained, and array and hash references are still released.
  The `table/new_clear` benchmark best time moved from 2.399 ms to 2.265 ms
  on the development host (500k-entry array, repeat 15).

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test` and
`make WITH_FFI=1 test-asan` are green.  New coverage:
`tests/ffi/162_array_init_aggregate.lua`,
`tests/ffi/163_bitfield_read_types.lua`,
`tests/ffi/164_preproc_if_unsigned.lua`,
`tests/jit/182_jit_off_hot.lua` and
`tests/compat/table_clear_large.lua`; `tests/ffi/104_bool_conversions.lua`
now expects boolean results from `_Bool` bitfields.  The source diff is
tagged `/* LUAR */` where it edits the upstream core and the vendored tree is
untouched.

## [0.212.0] — 2026-11-23

### Added

- `ffi.cdef` supports C preprocessor `#elif` chains: the first true branch
  wins, later branch expressions are not evaluated, `#else` is taken only
  when no earlier branch was, and `#elif` without `#if`, `#elif` after
  `#else` and duplicate `#else` are clear errors.  The bodies of inactive
  groups are not parsed at all, so dead `#include`, `#define`, `#error`,
  malformed `#elif` expressions and unknown directives cannot fail an
  otherwise usable declaration.  Compact `#if(expr)`/`#elif(expr)` and
  comments directly after `#else`/`#endif` are accepted.
- `ffi.cdef` ignores non-pack `#pragma` directives (diagnostic and
  optimisation hints such as `#pragma once` or `#pragma GCC ...`) instead
  of rejecting headers that carry them; `#pragma pack(n/push/pop)` still
  controls layout.

### Fixed

- J4 (`jit.opt.start("ir=1")`) no longer records a float-controlled
  `FORLOOP` with its integer-count emitter.  The recorder rejects a loop
  whose counter/limit/step slots are not all integers, so a loop such as
  `for i = 1.0, n do s = s + 1 end` can no longer hang or wrap; J2 or the
  interpreter handles it.
- `jit.flush()` now clears a Proto's stale J4 root pointer together with
  its pc/start/base fields.  A flushed IR loop recompiles on its next hot
  backedge instead of being blocked by the already-unmapped trace.

### Performance

- With `ir=1`, backedges that J4 does not own (a `while`/`repeat` loop, a
  float-controlled `for`, or a rejected trace) now fall through to the J2
  emitter instead of staying interpreted.  A compiled J4 root keeps
  ownership of its own backedge.

### Tests

New coverage: `tests/ffi/160_preproc_elif.lua`,
`tests/ffi/161_pragma_unknown.lua`, `tests/jit/179_j4_float_for.lua`,
`tests/jit/180_j4_flush_recompile.lua` and
`tests/jit/181_ir_j2_fallback.lua`.

## [0.211.0] — 2026-11-23

### Added

- `ffi.cdef` accepts C integer literals in decimal, hexadecimal, octal
  (`010` is eight) and binary (`0b1010`) form, with `u`/`l` suffixes, and
  rejects malformed digits instead of silently truncating them.
- `ffi.cdef` accepts single-character C constants (`'A'`, `'\n'`,
  `'\x41'`, `'\101'`) in enum values and array sizes.  They follow plain
  `char` signedness like LuaJIT; empty, multi-character and unknown escapes
  are clear errors.
- Preprocessor `#if`/`#else` expressions now evaluate C integer operators
  (`! ~ + - * / % << >> < <= > >= == != & ^ | && ||`), parentheses,
  `defined` with or without parentheses, decimal/hex/octal/binary literals
  and character constants.  Undefined identifiers are zero, as in C, and
  malformed expressions/division by zero report the `#if` line.

### Fixed

- J2's fast `repeat ... until` path no longer compares an integer loop
  index against the zero immediate of a non-integral float constant.  A
  loop such as `repeat i = i - 1 until i == 3.5` was emitted as `i == 0`
  and terminated instead of running to the interpreter's infinite loop; the
  shape now stays on the interpreter.

### Performance

- A J2 intrinsic that declines at runtime (out-of-range cdata call,
  metatable table, short array) is suspended only for the current call
  generation, not permanently.  Later calls of the same compiled loop retry
  the intrinsic, so one transient out-of-range input no longer downgrades a
  native loop to interpreted code.  A permanently unsuitable shape pays one
  helper attempt per call rather than one per backedge.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make WITH_FFI=1 test-fuzz`,
`make test-shared`, `make test-dist`, `make test-upstream`,
`make dynasm-check` and `tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/156_int_literal_bases.lua`,
`tests/ffi/157_char_constants.lua`,
`tests/ffi/158_preproc_if_expr.lua`,
`tests/ffi/159_j2_tint_retry.lua` and
`tests/jit/178_repeat_float_k.lua`; `tests/ffi/16_preproc.lua` now checks
that a full `#if` expression is evaluated.

## [0.210.0] — 2026-11-24

### Added

- J2 updates bounded cdata arrays held in closure upvalues in place:
  `a[i] = a[i] +|-|*|/|//|% v`, the bitwise family, shifts and unary
  `~`/`-`, with register, immediate and constant scalar operands.  The
  upvalue is re-resolved on every native entry, the GETUPVAL destination
  and arithmetic temporary are preserved, and a rebinding to a non-array
  declines so the interpreter raises the exact error.
- J2 reduces and updates enum-element cdata arrays.  Elements use the
  interpreter's unsigned 32-bit numeric view, including negative enum
  constants and values with the high bit set, and the store helpers apply
  the same `CT_ENUM` conversion as `ffi_convert`.
- J2 stores into store-only `_Bool` cdata arrays.  Pure fills, value
  slots, copies, source-scalar stores and two-source stores normalize any
  non-zero scalar to 1 (C `_Bool` semantics) instead of writing the raw
  low byte; bool element reads stay on the interpreter because they yield
  Lua booleans.

### Fixed

- A metatype `__new` handler is now dispatched when the CType object is
  called (`ct(...)`), matching LuaJIT.  The handler receives the type
  object and the original arguments, and all its results become the
  call's results.  `ffi.new`/`ffi.cast` keep the built-in constructor.
- `ffi.new` accepts a Lua string only for a 1-byte character pointer.
  `void *` and other pointer destinations now reject the initializer, as
  LuaJIT does, instead of silently reinterpreting the string bytes.
  `ffi.cast` and string arguments in calls remain permissive.
- J4 pointer-field reads/stores only accept the widths their helpers can
  actually address: 4/8-byte integers and 8-byte doubles.  `char *`,
  `short *` and `float *` fields previously used the wrong stride, which
  could return wrong values or overwrite neighbouring elements; they now
  stay on the interpreter.
- J4 scalar C-call returns preserve the interpreter's result type and
  width: 64-bit integer results stay cdata and the loop is interpreted,
  narrow signed/unsigned integers are extended according to the declared
  type, and `float`-returning `void` calls are read as 4-byte floats rather
  than doubles.
- CType objects no longer compare equal to an ordinary cdata value of the
  denoted type (`ffi.typeof("int") == ffi.new("int")` is false in both
  orders, as in LuaJIT); two CType objects of the same interned type still
  compare equal.
- The arm64 non-HFA large-union by-value argument override is no longer
  cleared immediately, restoring AAPCS64 by-reference passing.
- `jit.opt.start("hotloop=0")` now disables tracing for newly created
  Protos instead of silently keeping the default threshold.
- J4's slot-writer analysis now accounts for every IR op that writes a
  result slot, preventing a stale constant from being substituted for a
  later table/call result.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared`, `make test-dist`,
`make dynasm-check` and `tools/upstream-check.sh` are green.  New
coverage: `tests/ffi/148_metatype_new.lua`,
`tests/ffi/149_new_pointer_string.lua`,
`tests/ffi/150_j2_enum_array.lua`, `tests/ffi/151_j2_bool_fill.lua`,
`tests/ffi/152_j2_cdata_upval_update.lua`,
`tests/ffi/153_j4_call_widths.lua`,
`tests/ffi/154_j4_ptr_field_widths.lua`,
`tests/ffi/155_ctype_equality.lua` and `tests/jit/177_hotloop_zero.lua`.

## [0.209.0] — 2026-11-24

### Added

- J2 sums bounded cdata arrays captured as closure upvalues
  (`s = s + a[i]`).  The upvalue is re-resolved on every native entry, so
  rebinding it to another array is observed like the interpreter; strided
  and descending loops use the same FORLOOP key sequence as the register
  form.
- J2 fills cdata arrays held in closure upvalues (`a[i] = v`, `a[i] = i`
  and numeric constants), including 8-byte integer destinations.  The
  upvalue is re-resolved per entry and the GETUPVAL temporary keeps the
  live array after the run.
- J2 stores into 8-byte integer cdata destinations for element-wise copy,
  source-scalar arithmetic and two-source arithmetic.  These are pure store
  contexts: the helper applies the FFI C-store conversion and never loads
  the destination element into a Lua slot, so int64_t/uint64_t arrays no
  longer need to stay interpreted for writes.
- J2 updates integer cdata arrays in place with `a[i] = a[i] & v`, `|`,
  `~`, `<<`, `>>`, their immediate forms and unary `~a[i]`/`-a[i]`.  Lua's
  integer conversion, two's-complement wrap and shift rules are preserved
  (negative counts shift the other way, `|count| >= 64` yields zero), and a
  non-integral operand declines before the first store so the interpreter
  raises the exact error.
- J2 sums a raw table array reached through a constant table field
  (`s = s + obj.arr[i]`).  The field is re-read and validated on every
  native entry, so replacing it, shrinking the array or making it missing
  falls back to the interpreter; the GETFIELD/GETTABLE temporary keeps the
  last element.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared`, `make test-dist`,
`tools/upstream-check.sh` and `make dynasm-check` are green.  New
coverage: `tests/ffi/144_j2_cdata_upval_sum.lua`,
`tests/ffi/145_j2_cdata_i64_store.lua`,
`tests/ffi/146_j2_cdata_bitwise_update.lua`,
`tests/ffi/147_j2_cdata_upval_fill.lua` and
`tests/jit/176_field_table_sum.lua`.


## [0.208.0] — 2026-11-24

### Added

- J2 stores bounded cdata arrays with floor division and modulo:
  `a[i] = a[i] // v`, `a[i] = a[i] % v`, `a[i] = b[i] // v`,
  `a[i] = b[i] % v`, `a[i] = b[i] // c[i]` and `a[i] = b[i] % c[i]`,
  including register, immediate and constant scalar operands for the
  two-array forms.  The helpers follow Lua's negative-operand floor
  semantics and int wrap, keep the bytecode-visible temporaries, and
  decline an integer zero divisor before storing so the interpreter raises
  the exact `n//0`/`n%0` error.  Float zero follows the non-raising
  inf/NaN path.

### Fixed

- J4 side traces now always run the float/integer analysis.  Previously an
  integer-only root skipped it, so a side body with a float-constant
  `ADDK`/`SUBK`/`MULK`/`MODK`/`IDIVK` and no float guard was emitted with
  the integer constant 0 and retagged as an integer.  Unsupported float K
  ops now fall back to the interpreter; `MULK`/`DIVK` still specialize to
  their float forms.  The IR verifier also rejects unsupported float K
  constants before emission.
- The IR recorder initializes its per-instruction emit flag and marks the
  pending int64/field-chain paths explicitly.  A nested cdata field chain
  could previously consult an uninitialized value; the same initialization
  also keeps the int64 array fusion paths from depending on stack garbage.
- `ffi.copy` validates its source even when the requested length is zero.
  Numbers, tables, booleans and scalar cdata were silently accepted because
  the function returned before the source check; only a NULL (`nil`)
  zero-length source is accepted now.

## [0.207.0] — 2026-11-24

### Added

- J2 stores scaled bounded cdata arrays with `a[i] = b[i] +|-|*|/ v`,
  including register, immediate and constant scalar operands and the
  commutative add/multiply order.  The helper performs Lua's
  int-wrap/float-promotion arithmetic before the FFI element-store
  conversion and preserves the bytecode result temporary.
- J2 divides two bounded cdata arrays with `a[i] = b[i] / c[i]`, joining
  the existing add/subtract/multiply pair stores.  Division always
  produces a Lua float before the destination store conversion.
- J2 fills 8-byte integer cdata arrays with `a[i] = v|i|constant`
  (`int64_t` and `uint64_t` elements), including the out-of-range
  double-to-integer sentinel and unsigned wraparound.  Copy/update/pair
  forms stay interpreted because an 8-byte element read yields cdata, not
  a Lua number, and its temporary must remain observable.

### Fixed

- `string.format("%q", cdata)` now formats pointers, arrays, aggregates
  and CType objects through `tostring`, matching LuaJIT.  Previously only
  numeric cdata reached the wrapper and the others raised "value has no
  literal form".

### Performance

- Parsed C type names are cached per Lua state (bounded at 1024 distinct
  spellings) for `ffi.new`/`ffi.cast`/`ffi.sizeof`/`ffi.typeof`.  Cached
  lookups avoid reparsing the declaration on every call; successful
  forward-struct and later-typedef definitions still work.  A 200k-call
  lookup check measured `ffi.sizeof` at 62 ms cached versus 945 ms with a
  new spelling each time, and `ffi.typeof` at 64 versus 954 ms.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `tools/upstream-check.sh` and
`make dynasm-check` are green.  New coverage:
`tests/ffi/135_j2_cdata_scalar_store.lua`,
`tests/ffi/136_j2_cdata_pair_div.lua`,
`tests/ffi/137_j2_cdata_i64_fill.lua`,
`tests/ffi/138_ctype_string_cache.lua` and
`tests/ffi/139_format_q_cdata.lua`.

## [0.206.0] — 2026-11-23

### Added

- J2 runs bounded cdata array stores in the default tier:
  `a[i] = v`, `a[i] = i` and `a[i] = constant`, for 1/2/4-byte integer and
  4/8-byte float elements.  A bounds-checked C helper follows the
  interpreter's FORLOOP key sequence for any nonzero integer step, applies
  the FFI element-store conversion (including LuaJIT's out-of-range
  double-to-integer sentinel) and keeps pointer sources on the interpreter.
- J2 copies bounded cdata arrays with `a[i] = b[i]`, converting between
  integer widths and float/double element types at each store while
  preserving the source-element temporary.
- J2 updates bounded cdata arrays in place with
  `a[i] = a[i] +|-|*|/ v`, including register, immediate and constant
  scalar operands, with Lua's int-wrap/float-promotion rules followed by
  the C store conversion.
- J2 stores two-source cdata results with `a[i] = b[i] +|-|* c[i]` over
  bounded arrays, converting the computed value to the destination element
  type and preserving both source temporaries.
- `ffi.cast` accepts a Lua string for any pointer or function-pointer type,
  matching LuaJIT; `ffi.new` keeps its stricter initializer rules.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `tools/upstream-check.sh` and
`make dynasm-check` are green.  New coverage:
`tests/ffi/130_j2_cdata_store.lua`,
`tests/ffi/131_j2_cdata_copy.lua`,
`tests/ffi/132_j2_cdata_update.lua`,
`tests/ffi/133_cast_string_pointer.lua` and
`tests/ffi/134_j2_cdata_pair_store.lua`.

## [0.205.0] — 2026-11-23

### Added

- J2 runs two-source bounded cdata reductions in the default tier:
  `s = s + a[i] + b[i]`, the subtract form, and
  `s = s + a[i] * b[i]` (including `a[i] * a[i]`).  A bounds-checked C
  helper follows the interpreter's FORLOOP sequence for any nonzero integer
  step, preserves per-operation int wrap/float promotion, the observed
  element and product/result temporaries and the control slots, and is
  visible through `jit.stats().tint_hits`.  Pointer sources and mixed
  table/cdata pairs stay on the interpreter.

### Fixed

- The J2 table-fill intrinsic grew the array part with a zero-sized hash
  part.  Filling a table that already had a string, negative or high
  integer key silently dropped those entries.  The fill now uses
  `luaH_resizearray` and preserves them.
- J2 leaf-call intrinsics snapshotted extra arguments once.  A loop such as
  `s = s + f(i, i)` or `s = s + f(i, s)` therefore reused the first
  iteration's argument and returned a different result once hot.  The fast
  path now requires extra argument registers to be loop-invariant;
  constant arguments still compile.
- J4's integer `ADDK`/`SUBK`/`MULK` used x86 32-bit immediate forms, so
  constants such as `2^32` and `maxint` were truncated.  They now use the
  full-width scratch-register helpers, matching the interpreter.
- `ffi.new` of a union from a table ignored a named member other than the
  first, silently zeroing the union.  Named members are now selected by
  name, while positional entries still initialize only the first member.
- An aggregate lvalue initializes a `void *` in `ffi.new` and pointer
  assignments, as in LuaJIT; mismatched object pointers and numeric scalars
  remain rejected.
- `ffi.metatype` rejects a second registration for the same type even when
  the original table is passed again, matching LuaJIT and the documented
  one-metatype rule.  `__len`/`__pairs` on a type without a metatype now
  raise the intended cdata error instead of indexing a missing registry
  entry.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `tools/upstream-check.sh` and
`make dynasm-check` are green.  New coverage:
`tests/ffi/125_union_named_init.lua`,
`tests/ffi/126_void_pointer_aggregate.lua`,
`tests/ffi/127_metatype_single_registration.lua`,
`tests/ffi/128_no_metatype_dispatch.lua`,
`tests/ffi/129_j2_cdata_pair.lua`,
`tests/jit/173_fill_preserves_hash.lua`,
`tests/jit/174_leaf_arg_variation.lua` and
`tests/jit/175_j4_int64_k_constants.lua`.

## [0.204.0] — 2026-11-23

### Added

- J2 runs bounded cdata array reductions in the default tier:
  `for i = 0, n - 1 do s = s + a[i] end` for 1/2/4-byte integer and
  4/8-byte float elements.  A bounds-checked C helper follows the
  interpreter's FORLOOP count/index sequence, preserves int64 wrap,
  unsigned widening, int-to-float promotion and the post-loop element
  temporary, and is observed through `jit.stats().tint_hits`.  Pointer
  sources have no length and stay on the interpreter.
- Function symbols are cached per `ffi.C`/`ffi.load` namespace.  Repeated
  `ffi.C.fn` lookups return the same cdata object as LuaJIT (`rawequal` is
  true), avoid repeated `dlsym`/userdata allocation and keep the library
  alive for the cached pointer.  Variables and constants remain snapshots.

### Fixed

- Out-of-range double-to-integer conversions are defined and match
  LuaJIT's observable x86-64 behaviour instead of C undefined behaviour:
  signed overflow and NaN/infinity use the `INT64_MIN` sentinel,
  `[2^63, 2^64)` converts exactly, and `2^64` wraps to zero.  This covers
  `ffi.new`/`ffi.cast`, element and field stores, cdata arithmetic and
  numeric comparisons.
- J4 no longer records 8-byte integer struct/union fields.  A `long` or
  `int64_t` member read yields cdata int64, not a Lua integer; treating it
  as an integer could silently return a pointer-like value for
  `x = x + s.z` once the loop became hot.  Such loops now stay on the
  interpreter, while narrower integer fields keep tracing.
- `ffi.new` pointer initializers follow LuaJIT's type rules: numbers,
  numeric cdata and incompatible pointers are rejected; `void *`
  interoperates with object pointers, arrays decay to a matching pointer,
  and an aggregate initializes a pointer to its exact type.  The existing
  `char *` string convenience is preserved and `ffi.cast` stays
  permissive.

### Performance

- A 2M-element `double[?]` cdata sum measured 239 ms interpreted versus
  2.2 ms with the new J2 intrinsic; the `int[?]` form measured 249 ms
  versus 2.1 ms.  Two million repeated `ffi.C.abs` lookups dropped from
  960 ms to 476 ms with symbol caching.  These are development-host
  microchecks, not release gates.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared`, `make test-dist`,
`tests/upstream/run.sh` and `tools/upstream-check.sh` are green.  New
coverage: `tests/ffi/120_float_int_conversion.lua`,
`tests/ffi/121_j2_cdata_sum.lua`,
`tests/ffi/122_int64_field_no_trace.lua`,
`tests/ffi/123_new_pointer_strict.lua` and
`tests/ffi/124_symbol_cache.lua`.

## [0.203.0] — 2026-11-23

### Added

- FFI arrays decay to pointers for arithmetic and address comparison, as in
  C and LuaJIT: `a + 1`, `1 + a`, `a - 1`, `a - a`, `a == p` and compatible
  array/pointer ordering now work and produce pointer or integer results.
  Pointer ordering also requires compatible base types, and mixing function
  pointers with object pointers or arrays raises.
- J2 sums three raw arrays from any mix of register locals and closure
  upvalues (`s = s + a[i] + b[i] + c[i]`), re-resolving each upvalue at
  every entry and preserving the exact int-wrap/float-promotion order.
- J2 runs scaled raw-array reductions (`s = s + a[i] * k`) where the scalar
  is a numeric constant, a register local/parameter or a closure upvalue.
  The element and product registers keep their post-loop values.
- J2 raw-array reductions now follow the interpreter's FORLOOP key sequence
  for any nonzero integer step, including descending loops.  The
  single-array sum, pair sum/difference, dot product, three-array sum and
  scaled sum intrinsics share overflow- and bounds-checked strided walks.

### Fixed

- The method-add intrinsic used the GETFIELD key as the store key, so
  `function o:add(x) self.w = self.v + x end` accumulated into `self.v` and
  never updated `self.w`.  It now requires the same constant key for the
  read and write and a `self` receiver.
- The fast `while` peephole dropped an `i*i` temporary when the body also
  used `s = s * i`, `s = s - i` or `s = s / i`: the emitter selects one
  operation and only the square/linear forms write the temporary.  Such
  bodies fall back to the generic branch emitter.
- Generic bottom-tested `repeat` loops used a reusable local DynASM label
  for their exit.  On a negative-step body whose work precedes the
  increment, the exit label resolved incorrectly, leaving `eax` unset; the
  caller then re-ran the body one extra time (or looped).  The exit now
  uses the same epilogue label as ordinary `while` loops.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `make test-shared` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/ffi/119_array_decay.lua`,
`tests/jit/167_three_sum_upvalues.lua`,
`tests/jit/168_scaled_array_sum.lua`,
`tests/jit/169_strided_array_sum.lua`,
`tests/jit/170_method_distinct_field.lua`,
`tests/jit/171_while_temp_writes.lua` and
`tests/jit/172_repeat_negative_step.lua`.

## [0.202.0] — 2026-11-23

### Added

- J2 sums and subtracts two raw arrays in one C pass
  (`s = s + a[i] + b[i]` and `s = s + a[i] - b[i]`).  Register and closure
  upvalue arrays are supported, and the accumulator and every element or
  temporary register visible after the loop are updated with the interpreter
  value.  `jit.stats().tint_hits` observes the intrinsic.
- J2 computes dot products and sums of squares over raw arrays
  (`s = s + a[i] * b[i]` and `s = s + a[i] * a[i]`) with the interpreter's
  int64 wrap and mixed int/float promotion order.  The product temporary is
  preserved for code that reads it after the loop.
- FFI integer and length arguments accept numeric cdata: `ffi.new` VLA
  lengths, `ffi.sizeof`, `ffi.string`, `ffi.copy`, `ffi.fill`, `ffi.errno`
  and integer cdata array indices.  Float cdata is truncated for lengths but
  rejected as an array index, as in LuaJIT.

### Fixed

- The fast `while` peephole kept only the last step when the body wrote its
  induction variable more than once.  `while i < n do ...; i = i + 1;
  i = i + 1 end` ran with step 1 and silently produced a different result;
  such loops now fall back to the generic emitter/interpreter.
- `ffi.offsetof` reported packed bitfields relative to their first byte and
  returned a bit position for full-width bitfields.  It now matches LuaJIT:
  narrow packed fields are byte-relative, wider packed fields use the base
  type's storage unit, and a full-width bitfield is returned like a normal
  member.

### Tests

`make test`, `make WITH_FFI=1 test` and `make JIT=0 test` are green.  New
coverage: `tests/jit/164_fast_while_multi_inc.lua`,
`tests/jit/165_pair_array_sum.lua`, `tests/jit/166_dot_product.lua`,
`tests/ffi/117_offsetof_bitfields.lua` and
`tests/ffi/118_cdata_int_args.lua`.

## [0.201.0] — 2026-11-23

### Added

- J2 runs a `s = s + a[i] + b[i] + c[i]` intrinsic over three raw arrays.
  The intrinsic re-checks every table's array shape and each element tag, so
  short tables, metatables and non-numeric elements fall back without
  changing the visible accumulator.  `jit.stats().tint_hits` observes it.
- FFI metatypes dispatch `__add`, `__sub`, `__mul`, `__div`, `__idiv`,
  `__mod`, `__pow`, `__band`, `__bor`, `__bxor`, `__unm`, `__bnot` and
  `__concat`, matching LuaJIT's left-then-right handler selection and the
  duplicated operand pair for unary handlers.
- A metatype `__gc` is the default finalizer for its struct/union cdata.
  `ffi.gc(x, f)` replaces it and `ffi.gc(x, nil)` suppresses it, as in
  LuaJIT.
- Metatype `__tostring`, `__len` and `__pairs` apply to a pointer to the
  owning struct/union, as they already did for `__index`, `__newindex` and
  `__call`.

### Fixed

- J2 rejected only branch loops whose carried registers change type.  A
  straight-line body such as `t = u + i * 1.5; u = s - i` changed `u` from
  an integer to a float; the next native iteration read the double payload
  as an integer.  All non-specialised loops now require a single type per
  carried register and fall back to the interpreter otherwise.
- The fast `while` peephole compared a float limit as its raw 64-bit bit
  pattern.  A subnormal limit with bit pattern 100 ran the wrong number of
  iterations, and `while i < 100.0` could hang.  Float limits now use the
  generic branch emitter's exact mixed int/float comparison.
- J4 `ir_floatify` converted only the arithmetic chain rooted at the first
  float slot it saw.  Later independent `t = t * 1` or `u = s * -1` ops
  stayed integer MULK instructions on double operands.  A trace with an
  unconverted integer op on a float slot is now rejected.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test`,
`make WITH_FFI=1 test-asan`, `tests/upstream/run.sh` and
`tools/upstream-check.sh` are green.  New coverage:
`tests/jit/160_straight_type_change.lua`,
`tests/jit/161_three_table_sum.lua`,
`tests/jit/162_while_float_limit.lua`,
`tests/jit/163_ir_mixed_float.lua`,
`tests/ffi/114_metatype_arith.lua`,
`tests/ffi/115_metatype_gc.lua` and
`tests/ffi/116_metatype_pointer.lua`.

## [0.200.0] — 2026-11-23

### Added

- J2 sums a raw array captured in a closure upvalue (`local t = ...; ...
  s = s + t[i] ...`) with a table intrinsic that re-resolves the upvalue at
  every entry, so reassignment and metatable fallback keep working.
  Plain register-table sums keep their existing path.
- Raw array and keyed sums no longer stop at 4M remaining iterations.  The
  old cap made every backedge of a larger loop attempt and reject the
  intrinsic, which could run it slower than the interpreter.

### Fixed

- The fast `while`/`repeat` peephole no longer folds a body that writes its
  accumulator more than once.  `a = a + i*i; a = a*i` (and the sum/product,
  difference/product forms) matched both shapes; the emitter chose one and
  silently computed a different loop.  Such bodies now use the generic
  while decoder or the interpreter.
- A raw-table intrinsic that cannot handle the current iteration is dropped
  at that backedge instead of being retried forever.  A missing key late in
  a large keyed sum was quadratic; it now falls back to T0 after one
  attempt.
- FFI enums convert numerically as unsigned 32-bit values, matching LuaJIT:
  `ffi.new("enum E", -1)` still prints as `-1`, but `tonumber`, casts,
  arithmetic and comparisons use 4294967295.  Struct enum fields follow the
  same view.
- FFI integer power returns the `INT64_MAX` infinity sentinel for
  `0 ^ negative` instead of zero.  Unsigned cdata keeps its existing
  wrapping behaviour, as in LuaJIT.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test` and
`make WITH_FFI=1 test-asan` are green.  New coverage:
`tests/jit/157_upvalue_table_sum.lua`,
`tests/jit/158_while_multi_acc.lua`,
`tests/jit/159_table_sum_large.lua`,
`tests/ffi/112_enum_unsigned.lua` and
`tests/ffi/113_pow_zero_negative.lua`.

## [0.199.0] — 2026-11-23

### Added

- J2 decodes the loop's one raw array read (`GETI`/`GETTABLE`) anywhere in a
  branch body, not only as the first instruction.  `if cond then s = s + t[i]
  end` now runs natively while keeping the table/metatable/bounds guards and
  the exact exit PC.
- `jit.stats().tint_hits` reports successful raw-table intrinsic runs, so the
  table fill/sum fast paths are observable without timing.
- FFI integer arguments (lengths, `ffi.fill` byte, `ffi.errno`, array
  indices) use C conversion rules: finite Lua floats truncate towards zero
  and numeric strings are rejected.  NaN, infinity and out-of-range values
  raise instead of invoking an undefined C conversion.

### Fixed

- Branch-loop entry guards use the operand flavour for float `ADDK`/`SUBK`/
  `MULK`/`DIVK` and `UNM`.  These loops compiled but always failed their own
  integer guard, so float branch bodies silently stayed interpreted.
- Inlined leaf calls no longer turn a zero divisor into zero.  `leaf_eval()`
  now bails to the interpreter for `//`/`%` by zero, preserving the exact
  divide-by-zero error instead of finishing the loop with a wrong sum.
- Integer-accumulator raw table and keyed sums promote to float when the
  first float element or value is added, matching the interpreter's mixed
  arithmetic instead of falling back to the interpreter.

## [0.198.0] — 2026-11-23

### Added

- J2 executes compiled float-controlled `for` loops.  The VM recorded and
  compiled these backedges but never handed the next iteration to the
  generated code, so they ran on the interpreter despite appearing in
  `jit.stats().compiled`.  The float `FORLOOP` path now mirrors the integer
  one, including guard exits and `jit.flush()` invalidation.
- J2 compiles branch bodies (`if`/`else`, numeric `and`/`or`) inside
  float-controlled `for` loops.  Branch loops added integer entry guards for
  the control triplet regardless of `for_float`, so a float loop with an
  `if` always failed its own guard and silently stayed interpreted.

### Fixed

- A fused `acc = acc + t[const]` (`GETI`) no longer loses the bytecode
  result register.  `local x = t[1]; s = s + x` left `x` at its pre-loop
  value when the loop ran natively; the native path now materialises
  `R[A]`, and the fusion is rejected when the lookup result is also the
  accumulator.
- FFI metatype `__eq` is called for two references to the same struct or
  union cdata, matching LuaJIT.  Stock Lua short-circuits identical
  userdata; the FFI-aware equality hook now routes the pair through the
  handler, while `rawequal()` and cdata without an `__eq` handler keep raw
  identity.
- Pointer subtraction requires compatible base types, matching LuaJIT:
  same-size integer types (including enums) are compatible, while different
  struct tags, struct/union mixes, different element widths and function
  pointers are rejected.  Floating Lua offsets truncate towards zero, and
  NaN/infinite/out-of-range offsets behave as zero instead of an undefined
  integer conversion.

### Tests

`make test`, `make WITH_FFI=1 test`, `make JIT=0 test` and
`make WITH_FFI=1 test-asan` are green.  New coverage:
`tests/jit/146_geti_result.lua`, `tests/jit/147_float_for_native.lua`,
`tests/jit/148_float_for_branch.lua`, `tests/ffi/109_pointer_compat.lua`
and `tests/ffi/110_metatype_eq_identity.lua`.

## [0.197.0] — 2026-11-23

### Added

- J2 compiles leading constant-index array reads (`t[1]`, `OP_GETI`) with
  the 5.5 split-array representation.  The native path guards the table,
  the `1..asize` bound and the element tag, includes the fused
  `acc = acc + t[k]` form, and exits at the `GETI` bytecode on a shape or
  type mismatch.  Enabled with the existing `jit.opt.start("table=1")`
  opt-in.
- J2 compiles numeric `and`/`or` truth tests (`OP_TEST`/`OP_TESTSET`).
  A number or table is always truthy, but the tested register keeps an
  entry type guard, so a later call with `false`/`nil` falls back to the
  interpreter instead of running the native truthiness assumption.
- FFI metatypes dispatch `__eq`, `__lt`, `__le` and `__len` for struct and
  union cdata.  A handler on either operand is used, matching LuaJIT;
  numeric cdata, pointers and arrays keep their built-in FFI semantics.

### Fixed

- Pointer arithmetic subtracts the offset for `p - n` (previously it added
  it), and `void *` or pointers to incomplete object types are rejected
  instead of being treated as byte pointers.
- Pointer subtraction returns a Lua integer count of elements rather than
  an `int64_t` cdata, matching LuaJIT and avoiding a cdata allocation.
- J4/J2 exit snapshots preserve the collectable tag bit.  Restoring a
  snapshot used `ttypetag()`, which strips that bit, so a live table (or
  string/function) slot came back as a non-collectable value and the
  interpreter subsequently rejected it as "not a table".  The bug could
  corrupt any side exit with a heap value live in a register.

## [0.196.0] — 2026-11-22

### Added

- J2 folds a constant string-key field read (`t.x`) when the table is a
  local register and the loop cannot mutate a table.  A per-entry value
  guard compares the live field, so a changed or removed field invalidates
  the native variant and returns to the interpreter; missing fields and
  `__index` stay on the interpreter.  A field loop now runs natively instead
  of merely being recorded.
- `jit.stats().ir_side_parent` reports the root-loop start that produced an
  interior side exit, so side-trace tests remain meaningful when another
  Proto has since compiled its own root.
- FFI caches the prepared libffi call interface for scalar signatures, both
  for ordinary `ffi.C`/`ffi.load` calls and for the J4 trace call helpers.
  Repeated calls no longer rebuild the `ffi_cif` each time.
- `table.clear` clears the array and hash parts in C, preserving capacity
  and never invoking `__index`/`__newindex`.

### Fixed

- A hot loop that J2 cannot compile no longer blacklists every other loop
  in the same Proto.  Rejected backedges are remembered individually, so an
  inner `while` or a sibling numeric loop still gets compiled (this is what
  makes `numeric/mandel` run natively).
- `jit.flush()` resets the per-Proto hot state through the existing epoch
  field.  A flushed loop becomes hot and compiles again instead of staying
  permanently disabled; stale code/intrinsic slots are discarded on the
  next compile.

### Performance

- `numeric/mandel` best CPU time fell from about 20.9 ms to 13.5 ms on the
  development host because the inner `while` loop now compiles.
- `table/new_clear` fell from about 10.3 ms to 3.5–4.2 ms in the same
  harness.
- J4 scalar C calls improved by roughly 25–35% (`ffi_ccall3dd` 30.8→22.5 ms,
  `ffi_ccall2dd` 29.1→20.6 ms, `ffi_faddi_call` 25.0→16.1 ms); the same
  cached interfaces are used by ordinary calls.

## [0.195.0] — 2026-11-22

### Added

- J2 compiles integer floor division and modulo (`//`, `%`, `IDIVK`, `MODK`)
  with Lua's round-towards-negative-infinity rule.  Division by zero and the
  `INT64_MIN // -1` / `%-1` special cases exit to the interpreter so errors
  and wrapping stay exact.
- J2 compiles constant-left shifts (`OP_SHLI`, e.g. `3 << i`), including
  negative counts and counts of 64 or more.
- J2 compiles numeric `for` loops whose control values are floats, with the
  interpreter's limit/step/index layout, IEEE addition and NaN-aware
  termination.

### Fixed

- J2 table paths use Lua 5.5's split array representation (inverted `Value`
  array plus a separate tag array) and the collectable table tag.  The
  generic opt-in table emitter previously failed its tag guard on every
  iteration; once it ran, the old 16-byte access would have corrupted
  neighbouring array slots.
- The fast `s = s + t[i]` emitter advances the loop index and materialises
  the `GETTABLE` result slot, so a local assigned from the element is correct
  after the loop.
- FFI `_Bool` conversion follows C: every non-zero scalar, including a
  fractional, infinite or NaN float, becomes 1, and `_Bool` bitfields store
  and read the canonical 0/1 form.
- `luar.version_num` now encodes 0.195.0 (19500); the numeric minor
  component had lagged behind the release string.

## [0.194.0] — 2026-11-22

### Added

- J2 compiles register-count integer shifts (`OP_SHL`/`OP_SHR`), including
  negative counts, counts of 64 or more, and multiple shifts in one loop.
- J2 compiles integer and float unary minus (`OP_UNM`).  Integer negation
  wraps at `INT64_MIN`; float negation flips the IEEE sign bit.

### Fixed

- A J2 guard exit from a mixed integer/float comparison resumes at the
  comparison's bytecode PC.  Decoding zeroed the stored PC, so such an exit
  restarted the function and repeated its side effects.
- The specialised repeat emitter is selected only when the body consists of
  the matched increment/accumulator operations and `MMBIN`/`NOP`
  placeholders.  Extra assignments or branches are no longer dropped.
- A 64-bit FFI bitfield that starts at a non-zero bit offset spans nine
  bytes; loading or storing it stays inside the field instead of copying a
  ninth byte through a `uint64_t` temporary.

## [0.193.0] — 2026-11-22

### Fixed

- J2 rejects loops whose registers change type between iterations, instead
  of reading a float payload as an integer (or vice versa) after a
  branch-dependent assignment.
- Fast `while`/`repeat` loops no longer cache a limit that is also the
  accumulator or induction variable.
- Fast numeric, table and inlined-`__index` paths materialise their
  intermediate result in the bytecode register, so a local holding `i*i`,
  `i*const`, a table element or a method result is correct after the loop.
- Packed zero-width bitfields advance to their base type's natural boundary
  even inside `__attribute__((packed))` or `#pragma pack`.
- `#pragma pack(n)` packs consecutive bitfields with the same tight rules
  as `pack(1)`; ordinary members and aggregate alignment remain capped by
  `n`.

## [0.192.0] — 2026-11-22

### Added

- J2 compiles integer `&`, `|`, `~`, unary `~` and constant `<<`/`>>`
  loop bodies, including the `BANDK`/`BORK`/`BXORK` and `SHRI` forms.

### Fixed

- J2 keeps full-width integer constants in `ADDK`/`SUBK`/`MULK` and the
  inlined `__index` multiplier; operands no longer truncate to 32 bits.
- J2 compares mixed integer/float operands exactly, falling back to the
  interpreter at the `2^53` boundary instead of comparing rounded doubles.
- Packed unions of bitfields are sized by the bytes their bits occupy,
  matching the C compiler and `_Alignof`.
- `table.new` rejects negative and `INT_MAX`-overflowing array/record
  sizes instead of ignoring or wrapping them.

## [0.191.0] — 2026-11-22

### Added

- J4 fuses int64 array shifts (`CSHLI64`/`CSHRI64`), unary minus
  (`CNEGI64`) and bitwise not (`CBNOTI64`) in addition to the existing
  add/multiply/divide/modulo/bitwise forms.

### Fixed

- Fused int64 operations keep full 64-bit constant operands; constants
  above `INT_MAX` or `2^53` no longer truncate or lose precision.
- Fused `//`/`%` on `uint64_t` arrays use unsigned semantics.
- Fused int64 add/multiply use wrap-defined unsigned arithmetic, and
  `INT64_MIN / -1` / `% -1` no longer raise `SIGFPE` or invoke C undefined
  behaviour.
- Sanitizer builds no longer fault on entry to JIT-compiled code when the
  compiler's `-fsanitize=undefined` includes the function-type check
  (recent Clang); generated-code entry points opt out of that check only.

## [0.26.0] — 2026-11-19

### Changed

- Side-chain fallback uses the memory-form exact exit state; the runtime
  rollback snapshot was removed from the side path.
- Documented why J4 needs no native register-spill stub.

## [0.25.0] — 2026-11-19

### Added

- Native post-CALL suffix continuation for C and Lua calls, with
  `ir_cont_compiled`/`ir_cont_runs` stats.
- `tests/jit/69_call_cont.lua`.

## [0.24.0] — 2026-11-19

### Added

- Two-level scalar struct-field writes folded into one `CSETFIELD`/
  `CSETFIELDK`.
- `tests/ffi/22_trace_cdata.lua` now covers `o.inner.x = i` and
  `o.inner.y = 2.5`.

## [0.23.0] — 2026-11-19

### Added

- Two-level scalar struct-field reads folded into one `CGETFIELD`.
- `tests/ffi/22_trace_cdata.lua` now covers `o.inner.x`.

## [0.22.0] — 2026-11-19

### Added

- CALL-exit prefixes for C functions and callable tables, not only Lua
  closures.
- `tests/jit/68_call_c_exit.lua`.

## [0.21.0] — 2026-11-19

### Added

- Constant `float`/`double` struct/union field writes in J4.

## [0.20.0] — 2026-11-19

### Added

- `CSETFIELDK`: constant integer struct/union field writes in J4.
- `tests/ffi/22_trace_cdata.lua` now covers constant field writes.

## [0.19.0] — 2026-11-19

### Added

- `CSETFIELD`: scalar signed integer and `float`/`double` struct/union field
  writes in J4.
- `tests/ffi/22_trace_cdata.lua` now covers struct field reads and writes.

## [0.18.0] — 2026-11-19

### Added

- `CGETFIELD`: scalar signed integer and `float`/`double` struct/union field
  reads in J4, with bitfield rejection and bounds checks.
- `tests/ffi/22_trace_cdata.lua` now covers struct int and double fields.

## [0.17.0] — 2026-11-19

### Added

- `CSETF`: float/double cdata array and pointer writes in J4.
- `tests/ffi/22_trace_cdata.lua` now covers double copies.

## [0.16.0] — 2026-11-19

### Added

- `CSETI`: integer cdata array/pointer writes in J4, with bounds/type checks
  and no allocation.
- `tests/ffi/22_trace_cdata.lua` now covers int reads, int writes and double
  reads.

## [0.15.0] — 2026-11-19

### Added

- `CGETF`: double/float cdata array and pointer reads in J4, with float
  accumulation through the existing float specialization.
- `tests/ffi/22_trace_cdata.lua` now covers both int and double arrays.

## [0.14.0] — 2026-11-19

### Added

- FFI-in-trace subset: integer cdata array/pointer elements read through
  `CGETI` with an identity guard and bounds/type validation.
- `tests/ffi/22_trace_cdata.lua`; unsupported cdata shapes fall back.

## [0.13.0] — 2026-11-19

### Added

- Side-segment hash insertion coverage (`tests/jit/67_side_hash_insert.lua`).
- `j4/hash_insert` benchmark from the 0.12 cycle.

## [0.12.0] — 2026-11-19

### Added

- Hash insertion/rehash through J4 `TSET` with an L-aware loop ABI.
- `tests/jit/66_hash_insert.lua` and the `j4/hash_insert` benchmark.

## [0.11.0] — 2026-11-19

### Added

- Existing-cell J4 side `TSET` on tables with a metatable, while empty cells
  still honor `__newindex`.
- macOS C-module compile/load/require check in CI.
- `tests/jit/65_side_meta_tset.lua`.

## [0.10.0] — 2026-11-19

### Added

- Existing-hash-cell integer `TSET` in J4 side segments, without allocation
  or metamethod fallback.
- `tests/jit/64_side_hash_tset.lua` covering hash writes and reads.

## [0.9.0] — 2026-11-19

### Added

- `TSET` in chained J4 side segments, using exact-PC fallback instead of
  replaying an already-mutated prefix.
- `tests/jit/63_side_tset.lua` covering a side that performs a table write.

## [0.8.0] — 2026-11-19

### Added

- Full-width (`LUAR_IR_MAX_SLOTS` = 64) exit snapshot/restore selftest.
- Growing-write/TSET fallback regression test.
- macOS shared-dylib link/run and staged-install/pkg-config checks in CI.

## [0.7.1] — 2026-11-19

### Changed

- Renamed all display branding from “LuaR” to **Luar**.  Executables,
  modules, C symbols and `LUAR_*` macros are unchanged.

## [0.7.0] — 2026-11-19

### Added

- J4 float subtraction (`FSUB`) and division by constant (`FDIVK`).
- `tests/jit/61_ir_float_arith.lua`.
- Depth-4 chained side traces and blocked no-progress tracking from the
  0.6 cycle.

## [0.6.0] — 2026-11-19

### Added

- J4 side chains now reach depth 4 (parent + three children), reusing exact
  failure PCs and parent state.
- Blocked/no-progress PC tracking for side chain children.
- `tests/jit/60_side_chain_depth.lua` covering a four-closure chain.

## [0.5.0] — 2026-11-19

### Added

- Chained J4 side traces: a parent side can compile and execute one child
  segment at its exact failure PC, with depth-2 tracking and reuse.
- `tests/jit/59_side_chain.lua` covering closure-identity chaining.
- Exact side-failure PCs and mixed int/float root correctness from the 0.5
  cycle.

### Changed

- J4 side compilation rejects unsupported float shapes rather than emitting
  integer code for them.

## [0.4.0] — 2026-11-19

### Added

- Live homogeneous float-table J4 roots (`TGETF`, `FMULK`, `FADD`), including
  float constants such as `t[i] * 2.0`.
- J4 CALL-exit prefixes: non-inlineable calls execute the natively supported
  prefix, resume the interpreter at the CALL, and continue the loop.
- J4 benchmarks for float tables and CALL exits.

### Changed

- J4 table traces keep tag guards, including collectable table tags.
- Integer J4 roots reject table-typed arithmetic operands and float constants
  that have no integer specialization; such traces fall back safely.
- J4 helper failures preserve their exact exit PC across C helper calls.

### Fixed

- `x = t[i] * 2.0` no longer loses the double constant (integer `imul 0`).
- J4 stats now distinguish CALL exits (`ir_call_exits`).

## [0.3.0] — 2026-11-19

### Added

- Luar-only `j4` benchmark corpus covering integer, table-read,
  array→hash side-trace, one- and two-argument leaf-call, and multi-table
  paths; `bench/compare.sh` reports stock Lua/LuaJIT as skipped for `j4`.
- Two-argument integer leaf-call inlining in J4 roots.
- J4 benchmark and correctness coverage for exact side-failure resume,
  closure-guard fallback, cycle classification, `__newindex` fallback and
  table-write metatable rejection.
- J4 table traces now keep guards (collectable table tags) and report a
  per-instruction resume PC; native exit PCs are bounds-checked in `lvm`.
- The shared-library export map is an explicit public `luar.h` allowlist;
  macOS builds use `.dylib` names and `@rpath` install names.
- `make dist` requires a clean tree; staged install CI compiles and runs
  shared and static consumers through the installed `luar.pc`.

### Changed

- J4 side linking now records the root start separately from the native
  backedge for correct cycle classification.
- Side-code cache exhaustion no longer leaks generated code.
- Benchmark documentation no longer describes Luar as interpreter-only.

## [0.2.0] — 2026-11-18

### Added

- The default build level is now `-O3` (overridable with `CFLAGS`); it brings
  the interpreter `mandel` path to stock-Lua parity without changing
  semantics.
- FFI cdata bitwise/shift operators (`& | ~ << >>`, `__band`..`__bnot`),
  `//` and `^` with LuaJIT-compatible 64-bit promotion and masked shifts.
- FFI parser hardening: constant-expression arithmetic wraps in 64 bits,
  `INT64_MIN / -1` and `% -1` no longer trap, and deeply nested declarators
  or constant expressions raise a Lua error instead of overflowing the C
  stack, and function type ids are sized from their parts (no buffer
  overflow for long type names).  Found by the new deterministic cdef
  fuzzer.
- `string.format` integration for cdata: integer conversions and
  `%s`/`%q` follow LuaJIT; plain Lua values are unchanged.
- `ffi.gc(cb, fn)` now runs `fn` for callback cdata before releasing the
  closure, and `string.format` skips its cdata rewrite when no argument is
  cdata.
- Unions of any size up to 16 bytes, including mixed SSE/INTEGER
  eightbytes, odd sizes (9–15) and array/struct members, and structs
  containing them can be passed and returned by value.  Larger unions use
  the memory ABI when their size is a multiple of their alignment;
  oversized ones remain rejected.
- FFI structs with fixed array members (including arrays of structs) can be
  passed and returned by value; VLA/empty arrays and bitfield structs are
  rejected.
- `ffi.cdef` preprocessing: object-like and named/variadic function-like
  macros (`...`/`__VA_ARGS__`), `#undef`, nested argument substitution, and
  `#ifdef`/`#ifndef`/`#if`/`#else`/`#endif`, with macros expanded outside
  strings and comments and persisted across cdef calls.  Function-like
  macros, non-pack `#pragma` and complex `#if` expressions fail clearly;
  `<...>` includes use local resolution.  Token pasting (`##`) and parameter stringification (`#`)
  work in function macros, and `#error` text is expanded; quoted
  `#include "path"` resolves relative to the including file (cwd fallback)
  with include-guard/macro persistence and depth/size limits.  `<...>`
  paths use the same local resolution; there is no system include search.  `#pragma pack(n/push/pop)` sets byte-granular layout.
- Fixed the cdef preprocessor dropping the last character of indented lines
  (leading whitespace was subtracted from the expansion length twice).  This
  affected multiline enums and any indented declaration followed by commas.
- `ffi.cdef` constant expressions accept `sizeof(type)`, `_Alignof`,
  `offsetof` and `__builtin_offsetof`, including arrays and use inside
  array bounds/enums.
- `ffi.istype` follows LuaJIT pointer compatibility: a struct/union accepts
  a pointer to it and same pointer types match; `void *` has no special case.
- `ffi.offsetof` reports LuaJIT's bitfield form: storage-unit byte offset,
  bit position within the unit and width; byte-packed structs report the
  containing byte and bit offset within it.
- Callback cdata supports LuaJIT's `cb:set(function)` and `cb:free()`
  methods; freeing invalidates the pointer and later use is a clear error.
- `__attribute__((packed))`/`aligned(n)` are accepted before the struct tag
  as well as after the body; byte-granular/over-aligned layout and field
  access work.  On x86-64, a packed integer struct with one by-value
  argument and scalar return is called through a MEMORY-ABI stack thunk;
  other packed aggregates are rejected by value rather than mislayed.
- FFI bitfields for integer/enum/`_Bool` struct fields: GCC/x86-64
  bit-granular packing including mixed base types, byte-crossing fields,
  unnamed padding and zero-width alignment fields, signed extraction, masking on set, positional/named
  initializers; struct and union bitfields share the same layout engine,
  and bitfield structs can be passed/returned by value through grouped
  synthetic integer storage fields.
- `__thread`/`_Thread_local` globals are supported through the existing
  dlsym symbol path, with read/write access from Lua.
- `ffi.callback` also returns small scalar unions by value when the Lua
  callback returns a matching cdata.
- `ffi.callback` returns structs by value when the Lua callback returns a
  matching cdata, and also handles struct-by-value arguments reaching Lua
  (covered by the helper's `call_pair_cb`).
- `ffi.callback`: libffi closures that call Lua functions, with GC
  lifetime, error capture through `ffi.callback_error()`, and clear
  rejection of aggregate-return/variadic callback types.
- A real-consumer FFI test: `tests/consumer/luatorch.lua` loads the
  libtorch-backed `libluatorch.so` C ABI and runs tensor creation, `lt_add`,
  scalar reads and data transfer through `ffi.load`.
- Deterministic JIT differential fuzzing (`tests/jit/04_fuzz.lua`): 150
  generated chunks compare interpreter and compiled results bit-for-bit,
  including value flavours and mixed int/float arithmetic.
- JIT differential/stress coverage (`tests/jit/03_guards.lua`): every
  compiled-loop case is compared against an interpreter run, including
  overflow, empty loops, division, negative zero, `break` and type-changing
  call sites.  `make JIT=0 test` verifies the compiled-out configuration.
- J2 `for` loops now support native `break` exits (the compiler's `CLOSE`
  is a no-op when the whitelisted body has no closures); conditional
  `while` backedges remain conservative.
- Build: `-MMD` header dependencies make `make` rebuild when `Proto`,
  JIT or emitter headers change.
- J2 while-loop differential fuzzing (`tests/jit/05_while_fuzz.lua`):
  100 generated stepped loops compare interpreter and native results.
- J2 `while` support: simple integer-conditioned `while` loops (body without
  calls/tables/float conditions) run their remaining iterations natively;
  `break` and float conditions fall back.
- Small, HFA, mixed and large by-value unions plus packed aggregate
  arguments/returns/callbacks and Darwin TLS are enabled and tested on
  arm64.
- The macOS CI job now builds and tests the full FFI suite; `ffi.load`
  resolves `lib*.dylib`, and x86-64-only union/packed/TLS tests are gated
  behind the architecture.
- J3 raw table fill/sum intrinsics (default, `tint=0` disables):
  `t[i]=i` and `acc=acc+t[i]` loops are executed by C helpers, making
  `table/array` ~0.14x stock Lua (and faster than LuaJIT).
- Guard-exit driven loop variants: when a compiled numeric loop fails its
  type guards, a second variant is compiled from the live frame if a slot
  is free and `hotexit` exits have accumulated; successful variants are
  counted by `jit.stats().side_traces` (`jit.opt.start("hotexit=N")`,
  default 10) (int/float polymorphic loops); both variants are tried at each
  backedge.  `tests/jit/25_polymorphic.lua` covers it.
- Inline a simple closure shape: `f` with one integer upvalue doing
  `x = x + arg`, called for its side effect in a numeric loop.  The native
  loop updates the open upvalue directly; `object/closures` drops to ~0.01x
  stock Lua and beats LuaJIT.  Other call shapes still interpret.
- Inline a simple `__index` multiplier shape: an empty table with an
  `__index` function returning `k * N` is compiled to `acc += idx * N`,
  re-validating the table/metatable/function body at every native entry.
  `object/metatable` drops to ~0.01x stock Lua and beats LuaJIT.
- Inline a one-field method shape: `obj:add(i)` where the method body is
  `self.v = self.v + x` is executed by a C loop that computes the final field
  value and stores it once.  Handles table registers and upvalues;
  `object/method` drops to ~0.02x stock Lua and beats LuaJIT.
- Documented the entry-guard placement limitation preventing prefixed table
  loops from producing non-root side exits.
- Live side tests now assert depth and root-cycle classification.
- Documented the entry-guard placement limitation preventing prefixed table
  loops from producing non-root side exits.
- Live side tests now assert depth tracking as well as compilation and
  execution.
- Added guarded inlining of one-argument integer leaf calls in IR roots.
- Declared the J4 mid-loop side-trace milestone complete in the J4 document.
- Added a deterministic IR/side differential test over array/hash shapes.
- Added `__index` fallback coverage for table IR paths.
- Added mixed table/call interior side-trace coverage.
- Added multi-table interior side exits and recorded side depth.
- Added periodic interpreter yields (safepoints) for generated root traces,
  counted by `ir_yields`.
- Fixed `MMBINI` immediate-slot bounds checking, enabling prefixed table
  bodies in IR recording and true interior side exits (asserted by
  `tests/jit/45_ir_interior.lua`).
- Linked live side traces from IR-root table guard exits, including
  snapshot/restore and counters.
- Added live array-to-hash side traces: a guard exit compiles a generic
  hash-`TGET` side segment, executes it with snapshot/restore, and continues
  the loop.  Added `tests/jit/43_side_live.lua`.
- Added a generic hash-lookup primitive for future array-miss side traces.
- Expanded exit snapshots to 64 slots and added a restore selftest.
- Added side-failure/restore coverage for interior segments.
- Added the side-continuation emitter contract: interior segment + FORLOOP
  update returning continue/done/failure, with a selftest.
- Added live table-read and table-write IR execution (`TGET`/`TSET`) with
  table/key validation; array growth and float arithmetic fall back.
- Added IR fallback coverage for table loops and reset `ir_executed` on
  `jit.flush()`.
- Added opt-in live execution of generated root traces (`ir=1`) and fixed the
  DynASM arithmetic action scoping that had dropped the ADD store/tag.
- Added a trace-entry guard contract (`luar_trace_ir_guards_match`) and
  selftest for live-entry validation.
- Added interior-segment IR execution coverage via
  `jit.trace_ir().side_exec_selftest()`.
- Added integer trace-IR execution coverage via
  `jit.trace_ir().exec_selftest()`.
- Added integer trace-IR to x86-64 machine-code emission, compiled as a
  validation shadow (`jit.stats().ir_compiled/ir_code_bytes`).
- Added J4 side-link metadata: depth cap 4, root-cycle detection and IR
  type/liveness analysis.
- Added J4 interior guard-exit IR recording (one segment per Proto) and
  table/K-op IR ops, counted by `jit.stats().ir_side_traces/ir_side_ops`.
- Added a J4 numeric-loop IR recorder wired into the hot hook, counted by
  `jit.stats().ir_traces`, `ir_ops` and `ir_aborts`.
- Added the independent J4 tracing-IR foundation (`luar_trace.c`): typed
  values, guards, exits, a verifier, live-slot exit snapshots/restore and a
  selftest exposed as `jit.trace_ir()`.
- Code slots record their entry guard tags and dispatch to the matching
  variant (`jit.stats().sig_hits`), avoiding calls into a known-mismatched
  variant.
- Mid-loop table guards now return the exact failing bytecode PC (reported as
  `jit.stats().last_exit_pc`) and resume the interpreter at that instruction,
  preserving prior iteration state.  This is side-exit state capture, not a
  recorded side trace.
- Inline branchy two-parameter leaves through the generic integer evaluator.
- Inline four-parameter leaf calls through the bounded evaluator.
- Inline branchy three-parameter leaves through the generic evaluator.
- Inline three-parameter leaf calls (`a*b+c`, `a*b*c`, `a+b+c`, `a-b-c`)
  whose result feeds a numeric accumulator; second and third arguments are
  read from their loop-body slots and guarded as integers.
- Inline simple branch-containing integer leaves: comparison + JMP arms
  (`if x > K then return x*2 else return x+1`), plus a bounded evaluator for
  short branchy bodies with comparisons, JMP, booleans and arithmetic.
- Inline two-parameter straight-line integer leaves feeding a numeric
  accumulator, including `a*b+b`, `a*b`, `a+b` and `a-b`; the second argument
  is read from its loop-body slot and guarded as an integer.
- Inline one-parameter leaf arithmetic calls feeding a numeric accumulator
  (`s = s + f(i)`), including straight-line integer chains with affine
  `x*K+C` fast folding and a bounded general evaluator for
  `x*K`, `x+K`, `x*x`, `x+x`, `(x+K)*K`, squares plus offsets and similar
  leaf bodies.  The closure Proto
  and bytecode are revalidated each entry; `object/leaf_call` runs at ~0.04x
  stock Lua and beats LuaJIT.
- Keyed raw table fill/sum intrinsics (`t[keys[i]] = i`,
  `s = s + t[keys[i]]`) with hash presizing: `table/hash` drops to ~0.43x
  stock Lua.  Keys may be function parameters or closure upvalues.
- The hot-loop hook now recognises a Proto whose first loop is an intrinsic,
  so subsequent loops in the same function can be recorded and intrinsic
  compiled too.  Generic table emission remains opt-in
  (`jit.opt.start("table=1")`): raw integer array
  stores (`t[i] = i`) and accumulation (`acc = acc + t[i]`), including
  register-cached fill/sum fast paths,, with metatable/bounds/tag guards
  that bail before the current iteration.  Both are correct but not yet
  faster than the interpreter, so they are off by default.
- Early J3 coverage: a read-only integer raw-array lookup
  (`t[i]`, or fused `acc = acc + t[i]`) compiles for one table at the body
  start, with bounds/tag guards that fall back before the current iteration.
  It is experimental and not yet faster than the interpreter.
- J4 peephole: `for` loops with `acc = acc * i` keep the accumulator and
  loop counters in GPRs (integer or float accumulator).
- J4 peephole: `for` loops with `acc = acc + i * i` keep acc/index/count
  in GPRs (integer or float accumulator); a direct 20M-iteration
  sum-of-squares runs ~16x faster than the interpreter.
- J4 peephole: `while i < limit do acc = acc + i; i = i + 1 end` keeps the
  accumulator/index/limit in GPRs; prefix-sum while loops run ~12x faster
  than the interpreter in a direct 20M-iteration measurement; the
  increment can be any nonzero immediate (e.g. `i = i + 2`), and a float
  accumulator keeps `acc = acc + i * const` in an XMM register.  The same
  fast path recognises `acc = acc + i * i` (~10x), including float
  accumulators, and product loops
  `acc = acc * i` with integer or float accumulators.
- J4 peephole: `acc = acc + i` integer loops keep the accumulator and loop
  counters in GPRs; `numeric/int_sum` drops from ~5.9 ms to ~3.9 ms (0.11x
  stock Lua, faster than LuaJIT).
- J4 peephole: `acc = acc + i * const` now covers integer and float
  accumulators; integer constants beyond 32 bits are loaded once.
- J4 peephole: `acc = acc + i * const` float loops keep the accumulator in
  an XMM register and the loop counters in GPRs; `numeric/float_loop` drops
  from ~11 ms to ~6.8 ms (0.25x stock Lua).
- J2 float/double comparisons (`<`, `<=`, `>`, `>=`, `==`, `!=`, including
  NaN-false semantics) work in native `if` branches and `while` conditions.
- J1/J2 can keep two native loops per `Proto` (first and most recent),
  with a bloom of attempted backedges; functions with sequential numeric
  loops compile more than one.
- `jit.opt.start("hotloop=N")` configures the hot threshold for newly
  created Protos.
- `jit.dump("t"/"i")` prints recorded bytecode snapshots and linear IR to
  stderr, matching the LuaJIT-style debugging surface without file/function
  sinks.
- J2 branch support: integer comparisons (`<`, `<=`, `>`, `>=`, `==`, `!=`)
  and forward `if`/`else` jumps inside a whitelisted loop body are emitted as
  guarded native branches; float comparisons and backward inner loops fall
  back to the interpreter.
- J2 native loops (x86-64): a hot `for` or `while` loop whose body is numeric register
  arithmetic (MOVE/LOADI/LOADF/LOADK/ADDI/ADD/SUB/MUL/DIV, the K variants
  and MMBIN, with int/double conversions) is compiled with DynASM and runs
  its remaining iterations directly on the Lua stack slots, with tag guards
  and exact FORLOOP semantics.  In-place accumulator peepholes bring
  `numeric/int_sum` to LuaJIT parity (5.9 ms) and `float_loop` to 11.1 ms;
  integer constants used in float arithmetic convert correctly, and
  type-changing loop-carried registers fall back to the interpreter.  `jit.status()` is now `true` and
  `luar.features.jit` is enabled on x86-64; other hosts keep the interpreter.
- J1 trace recorder: hot-loop counters, trace selection, bytecode
  snapshots, `jit.stats()`, `jit.trace()`, `jit.traces()`, a linear IR
  dump (`jit.ir()`), working `jit.flush()`/`jit.off()` recording control.
  No machine code is generated and `jit.status()` remains `false`.
- `make shared` builds `libluar.so.0.1.0` with SONAME `libluar.so.0` and the
  `libluar.so.0`/`libluar.so` symlinks, from separate `.pic.o` objects. An
  ELF export map (`etc/libluar.map`) limits the dynamic symbol table to the
  Lua 5.5 C API and `luar_*`. `make install` installs it next to
  `libluar.a`; `make test-shared` links an embedding host and the CLI
  against it and loads a stock Lua 5.5 C module. `make clean` removes the
  shared library, symlinks and PIC objects.

## [0.1.0] — 2026-11-17

The first Luar release: Lua 5.5.1 only, a LuaJIT-style surface on top, and
the machinery to keep following Lua.

### Added

- `luar` and `luarc` binaries, `libluar.a`, installable with `PREFIX`,
  `luar.pc` and a man page. Bytecode is the official Lua 5.5.1 format and is
  interchangeable with `lua`/`luac` 5.5.1.
- The Lua 5.5.1 core, vendored pristine in `vendor/lua-5.5.1/` and derived
  into `src/`, with the full language: integers, `<const>`/`<close>`,
  `global` declarations, read-only loop variables, `table.create`, and the
  5.5 standard library.
- `luar` identity table (`version`, `lua_version`, `features`, `os`,
  `arch`), `LUAR_INIT`, and `luar/5.5` module directories ahead of the Lua
  ones.
- `table.new` and `table.clear`.
- FFI (0.2 preview, `WITH_FFI=1`): `cdef` parser, C type model and layout,
  cdata allocation/access, int64/uint64, metatypes and finalizers,
  `ffi.C`/`ffi.load` calls through libffi (struct-by-value and variadic
  calls included), `ffi.errno`, plus `type()`/`tonumber()` integration and
  NULL-pointer semantics.
- `jit` control surface: `version`, `version_num`, `os`, `arch`, `status`,
  `on`, `off`, `flush`, `opt.start`. `jit.status()` truthfully returns
  `false`: no native code generator ships in 0.1.
- Extended `luaL_openlibs` that opens the Luar extensions for embedders.
- LuaJIT-compatible CLI: `-j on|off|flush|opt=...|v` and
  `-b [-s] input output` bytecode compilation.
- Stock Lua 5.5 C modules load unchanged (C ABI preserved, exported symbols);
  `tests/cli.sh` builds one with the system headers and runs it.

### Documentation

- `doc/architecture.md` — value model, tiers, why the Lua 5.5 core is the
  semantic authority, upstream-follow design.
- `doc/roadmap.md` — 0.1 → 1.0 milestones with exit criteria.
- `doc/lua55-only.md` — the practical 5.5-only guide: reserved words,
  native bitwise operators, removed legacy names, strict C API.
- `doc/compatibility.md` — the 5.5-only contract and the LuaJIT API matrix.
- `doc/testing.md` — suite layout, differential testing, sanitizers.
- `doc/upstream.md` — vendor/baseline policy and the Lua 5.6 adoption
  checklist.
- `doc/adr/0001`–`0003` — core choice, libffi, upstream deltas.

### Tests and tooling

- Semantics suite that also passes under stock Lua 5.5.1, including a
  native-bitwise-operator suite and a strict-5.5 regression suite.
- Differential suite: identical stdout and exit status under `lua` and
  `luar`.
- Official Lua 5.5.1 test suite runner (`tests/upstream/run.sh`); basic mode
  passes 31/31 files and the canonical `final OK !!!`.
- CLI/ABI/embedding tests, and `tools/upstream-check.sh` +
  `tools/upstream-sync.sh` with a checked-in delta baseline.
- GitHub Actions CI for Linux (and an optional macOS job).

### Removed

- The vendored LuaJIT 2.1 tree (`vendor/luajit/`).  Only DynASM was kept, in
  `dynasm/`, and its backends were ported from the Lua 5.1 `bit` library to
  native Lua 5.5 operators (byte-identical generated code).
- The LuaJIT-compatible `bit` library.  Lua 5.5 has native `&`, `|`, `~`,
  `<<` and `>>`; a 5.1-era shim does not belong in a 5.5-only runtime.
- Every `LUA_COMPAT_*` switch and code path: `LUA_COMPAT_GLOBAL`,
  `LUA_COMPAT_MATHLIB`, `LUA_COMPAT_APIINTCASTS`, the legacy API macros
  (`lua_strlen`, `lua_objlen`, `lua_equal`, `lua_lessthan`,
  `luaL_checkint`, ...), and the deprecated math functions.
- `doc/porting-from-luajit.md`; Luar documents only the current Lua line.

### Known limitations

- The FFI is opt-in and still 0.2-preview: bitfields, preprocessor macros
  and C→Lua callbacks are not implemented (see `doc/ffi.md`).
- No native JIT. Performance is stock Lua 5.5 interpreter performance; see
  `doc/performance.md` for measured numbers against Lua 5.5.1 and LuaJIT 2.1.
- Only Lua 5.5 is supported.  There is no compatibility mode for any older
  Lua version, and LuaJIT's C API/bytecode are not supported.
