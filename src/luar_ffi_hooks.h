/*
** luar_ffi_hooks.h -- narrow VM hooks for the Luar FFI.
**
** These declarations are compiled into both builds; the FFI build provides
** the real implementation and luar_ffi_stub.c provides inert fallbacks.
** The fast paths only handle successful scalar array/pointer reads; every
** error, 8-byte scalar, aggregate, metatype or non-cdata case returns 0 and
** falls through to the regular metamethod path, so observable behaviour is
** unchanged.
**
** See Copyright Notice in lua.h and COPYRIGHT.
*/

#ifndef luar_ffi_hooks_h
#define luar_ffi_hooks_h

#include "lua.h"

#include "lobject.h"

/* Try a direct numeric read from an FFI cdata array/pointer.  Returns 1 and
** stores the result in 'out' on success, 0 to use the normal __index path. */
LUAI_FUNC int luar_ffi_try_get (lua_State *L, const TValue *t,
                               lua_Integer key, TValue *out);
LUAI_FUNC int luar_ffi_try_set (lua_State *L, const TValue *t,
                               lua_Integer key, const TValue *v);
LUAI_FUNC int luar_ffi_try_get_field (lua_State *L, const TValue *t,
                                     const TString *name, TValue *out);
LUAI_FUNC int luar_ffi_try_set_field (lua_State *L, const TValue *t,
                                     const TString *name, const TValue *v);
LUAI_FUNC int luar_ffi_try_tforcall (lua_State *L, StkId ra, int nres);

#endif
