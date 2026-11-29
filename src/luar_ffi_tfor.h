/*
** luar_ffi_tfor.h -- shared layout for the bulk-iterator TFORCALL fast path.
**
** The VM checks the iterator closure and the state magic, then reads the
** state directly for float32/float64 elements.  All other element kinds
** stay in luar_ffi_try_tforcall (or the regular luaD_call), so this header
** only needs the scalar fields used by the inline float path.
**
** See Copyright Notice in lua.h and COPYRIGHT.
*/

#ifndef luar_ffi_tfor_h
#define luar_ffi_tfor_h

#include "lua.h"
#include "lobject.h"

struct FFIState;
struct CType;

enum {
  LUAR_ARR_BOOL = 0,
  LUAR_ARR_ENUM = 1,
  LUAR_ARR_INT = 2,
  LUAR_ARR_UINT = 3,
  LUAR_ARR_I64 = 4,
  LUAR_ARR_F32 = 5,
  LUAR_ARR_F64 = 6,
  LUAR_ARR_AGG = 7,	/* struct/union reference */
  LUAR_ARR_PTR = 8	/* pointer value */
};

#define LUAR_ARRAY_ITER_MAGIC 0x41524954u  /* "ARIT" */

typedef struct ArrayIterState {
  uint32_t magic;
  void *base;
  struct FFIState *S;
  struct CType *elem;
  lua_Integer idx;
  lua_Integer count;
  size_t esz;
  lua_Integer step;	/* signed element stride, default 1 */
  int kind;
  uint8_t width;	/* element width in bytes (1/2/4/8) */
  uint8_t is_unsigned;
} ArrayIterState;

LUAI_FUNC int luar_ffi_array_values_next (lua_State *L);
LUAI_FUNC int luar_ffi_array_iter_next (lua_State *L);
LUAI_FUNC int luar_ffi_array_numbers_next (lua_State *L);

#endif
