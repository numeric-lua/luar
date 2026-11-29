/*
** luar_core_hooks.h -- narrow core helpers used by the FFI wrappers.
**
** See Copyright Notice in lua.h and COPYRIGHT.
*/

#ifndef luar_core_hooks_h
#define luar_core_hooks_h

#include "lua.h"

/* True when the value at 'idx' is the base library's built-in type(). */
int luar_baselib_is_builtin_type (lua_State *L, int idx);
int luar_baselib_is_builtin_tonumber (lua_State *L, int idx);
int luar_ffi_type_is_cdata (lua_State *L, int idx);
int luar_strlib_is_builtin_format (lua_State *L, int idx);
int luar_strlib_format (lua_State *L);

#endif
