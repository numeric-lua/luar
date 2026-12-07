/*
** luar_trace.c -- tracing-IR construction, verification and exit snapshots.
*/
#include "lprefix.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "lua.h"
#include "lobject.h"
#include "lstate.h"
#include "lopcodes.h"
#include "ltable.h"
#include "lstring.h"
#include "ltm.h"
#include "luar_trace.h"
#include "luar_jit.h"

void luar_trace_ir_init (LuaR_TraceIR *t, Proto *proto, int32_t startpc,
                         int32_t maxslots, int depth) {
  memset(t, 0, sizeof(*t));
  t->proto = proto;
  t->startpc = startpc;
  t->maxslots = maxslots;
  t->depth = depth;
}

int luar_trace_ir_emit (LuaR_TraceIR *t, const LuaR_IRIns *ins) {
  if (t->nins >= LUAR_IR_MAX_INS)
    return 0;
  t->ins[t->nins++] = *ins;
  return 1;
}

int luar_trace_ir_add_exit (LuaR_TraceIR *t, const LuaR_IRExitState *ex) {
  if (t->nexits >= LUAR_IR_MAX_EXITS || ex->nslots > LUAR_IR_MAX_SLOTS)
    return 0;
  t->exits[t->nexits++] = *ex;
  return 1;
}

static int valid_slot (const LuaR_TraceIR *t, int s) {
  return s >= 0 && s < t->maxslots && s < LUAR_IR_MAX_SLOTS;
}

int luar_trace_ir_verify (const LuaR_TraceIR *t, char *err, size_t errlen) {
  int i;
  if (t == NULL) {
    if (err != NULL && errlen > 0) snprintf(err, errlen, "null trace");
    return 0;
  }
  if (t->maxslots <= 0 || t->maxslots > LUAR_IR_MAX_SLOTS) {
    if (err != NULL && errlen > 0) snprintf(err, errlen, "bad slot count");
    return 0;
  }
  if (t->depth < 0 || t->depth > LUAR_IR_MAX_DEPTH) {
    if (err != NULL && errlen > 0) snprintf(err, errlen, "bad depth");
    return 0;
  }
  for (i = 0; i < t->nins; i++) {
    const LuaR_IRIns *in = &t->ins[i];
    switch (in->kind) {
      case LUAR_IR_KINT:
      case LUAR_IR_KFLOAT:
        break;
      case LUAR_IR_LOADI:
      case LUAR_IR_KBOOL:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad kbool");
          return 0;
        }
        break;
      case LUAR_IR_KSTR:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad kstr");
          return 0;
        }
        break;
      case LUAR_IR_LOADF:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad loadi");
          return 0;
        }
        break;
      case LUAR_IR_ADDI:
      case LUAR_IR_ADDK:
      case LUAR_IR_SUBK:
      case LUAR_IR_MULK:
      case LUAR_IR_DIVK:
      case LUAR_IR_MODK:
      case LUAR_IR_IDIVK:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad addi");
          return 0;
        }
        /* LUAR: these integer K ops have no float form.  A float constant
        ** is recorded with ival == 0 and must be rejected before emission;
        ** MULK/DIVK are excluded because ir_floatify turns their float
        ** constants into FMULK/FDIVK. */
        if ((in->kind == LUAR_IR_ADDK || in->kind == LUAR_IR_SUBK ||
             in->kind == LUAR_IR_MODK || in->kind == LUAR_IR_IDIVK) &&
            in->kfloat) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad kconst");
          return 0;
        }
        break;
      case LUAR_IR_SLOAD:
      case LUAR_IR_SSTORE:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad slot");
          return 0;
        }
        break;
      case LUAR_IR_ULOAD:
        if (!valid_slot(t, in->a) || in->ival == 0 ||
            in->nval < 0.0 || in->nval > 255.0 ||
            (double)(int)in->nval != in->nval) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad uload");
          return 0;
        }
        break;
      case LUAR_IR_GUARD:
        if (!valid_slot(t, in->a) ||
            in->b < LUAR_IR_TAG_INT ||
            in->b > LUAR_IR_TAG_USERDATA) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad guard");
          return 0;
        }
        break;
      case LUAR_IR_ADD:
      case LUAR_IR_SUB:
      case LUAR_IR_MUL:
      case LUAR_IR_DIV:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad arith");
          return 0;
        }
        break;
      case LUAR_IR_CALLEXIT:
        if (in->pc < 0) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad callexit");
          return 0;
        }
        break;
      case LUAR_IR_CGUARD:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad cguard");
          return 0;
        }
        break;
      case LUAR_IR_TGETF:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tgetf");
          return 0;
        }
        break;
      case LUAR_IR_ITOF:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad itof");
          return 0;
        }
        break;
      case LUAR_IR_FADDI:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad faddi");
          return 0;
        }
        break;
      case LUAR_IR_FMULK:
      case LUAR_IR_FADD:
      case LUAR_IR_FSUB:
      case LUAR_IR_FDIVK:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad float op");
          return 0;
        }
        break;
      case LUAR_IR_CBANDI64:
      case LUAR_IR_CBORI64:
      case LUAR_IR_CBXORI64:
      case LUAR_IR_CSHLI64:
      case LUAR_IR_CSHRI64:
      case LUAR_IR_CNEGI64:
      case LUAR_IR_CBNOTI64:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad cbiti64");
          return 0;
        }
        break;
      case LUAR_IR_CMODI64:
      case LUAR_IR_CUMODI64:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad cmodi64");
          return 0;
        }
        break;
      case LUAR_IR_CDIVI64:
      case LUAR_IR_CUDIVI64:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad cdivi64");
          return 0;
        }
        break;
      case LUAR_IR_CMULI64:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad cmuli64");
          return 0;
        }
        break;
      case LUAR_IR_CSETI64:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad cseti64");
          return 0;
        }
        break;
      case LUAR_IR_CADDI64:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad caddi64");
          return 0;
        }
        break;
      case LUAR_IR_CCPYI64:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad ccpyi64");
          return 0;
        }
        break;
      case LUAR_IR_CGETI:
      case LUAR_IR_CGETF:
      case LUAR_IR_CSETI:
      case LUAR_IR_CSETF:
      case LUAR_IR_CGETFIELD:
      case LUAR_IR_CSETFIELD:
      case LUAR_IR_CSETFIELDK:
      case LUAR_IR_CPGETI:
      case LUAR_IR_CPGETF:
      case LUAR_IR_CPSETI:
      case LUAR_IR_CPSETF:
      case LUAR_IR_CPGETI64:
      case LUAR_IR_CPSETI64:
      case LUAR_IR_CCALL0I:
      case LUAR_IR_CCALL0D:
        break;
      case LUAR_IR_CCALL1DI:
      case LUAR_IR_CCALL1DD:
      case LUAR_IR_CCALL1FF:
      case LUAR_IR_CCALL1I:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad ccall1i");
          return 0;
        }
        break;
      case LUAR_IR_TSETDYN_KB:
      case LUAR_IR_TSETDYN_KI:
      case LUAR_IR_TSETDYN_KS:
      case LUAR_IR_TSETDYN_KF:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetdynkf");
          return 0;
        }
        break;
      case LUAR_IR_TSETDYN:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetdyn");
          return 0;
        }
        break;
      case LUAR_IR_TSETUPKN:
        break;
      case LUAR_IR_TSETUPKV:
      case LUAR_IR_TSETUPKT:
        if (!valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetupt");
          return 0;
        }
        break;
      case LUAR_IR_TSETUPKB:
        break;
      case LUAR_IR_TSETUPKS:
        break;
      case LUAR_IR_TSETUPKI:
        break;
      case LUAR_IR_TSETUPKF:
        break;
      case LUAR_IR_TSETKDB:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetkdb");
          return 0;
        }
        break;
      case LUAR_IR_TSETKB:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetkb");
          return 0;
        }
        break;
      case LUAR_IR_TSETKT:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetkt");
          return 0;
        }
        break;
      case LUAR_IR_TSETKS:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetks");
          return 0;
        }
        break;
      case LUAR_IR_TSETKKS:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetkks");
          return 0;
        }
        break;
      case LUAR_IR_TSETKKF:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetkkf");
          return 0;
        }
        break;
      case LUAR_IR_TSETKF:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetkf");
          return 0;
        }
        break;
      case LUAR_IR_TSETKK:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetkk");
          return 0;
        }
        break;
      case LUAR_IR_TLEN:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tlen");
          return 0;
        }
        break;
      case LUAR_IR_STRLEN:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad strlen");
          return 0;
        }
        break;
      case LUAR_IR_CONCATN:
        if (in->ival < 2 || in->ival > 32 ||
            in->a + in->ival > t->maxslots) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad concatn");
          return 0;
        }
        break;
      case LUAR_IR_CONCAT3:
        if (in->a + 2 >= t->maxslots) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad concat3");
          return 0;
        }
        break;
      case LUAR_IR_CONCAT2:
        if (in->a + 1 >= t->maxslots) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad concat2");
          return 0;
        }
        break;
      case LUAR_IR_TGETKT:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tgetkt");
          return 0;
        }
        break;
      case LUAR_IR_TGETKB:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tgetkb");
          return 0;
        }
        break;
      case LUAR_IR_TGETKS:
      case LUAR_IR_TGETKF:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tgetkf");
          return 0;
        }
        break;
      case LUAR_IR_TGETK:
      case LUAR_IR_TSETK:
        if (!valid_slot(t, in->a) ||
            (in->kind == LUAR_IR_TSETK && !valid_slot(t, in->b))) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tsetk");
          return 0;
        }
        break;
      case LUAR_IR_TGETI:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tgeti");
          return 0;
        }
        break;
      case LUAR_IR_TSETIF:
      case LUAR_IR_TSETIS:
      case LUAR_IR_TSETIB:
      case LUAR_IR_TSETIT:
      case LUAR_IR_TSETI:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tseti");
          return 0;
        }
        break;
      case LUAR_IR_TNEW:
        if (!valid_slot(t, in->a)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tnew");
          return 0;
        }
        break;
      case LUAR_IR_CCALL2II:
      case LUAR_IR_CCALL2DI:
      case LUAR_IR_CCALL2ID:
      case LUAR_IR_CCALL2FI:
      case LUAR_IR_CCALL2IF:
      case LUAR_IR_CCALL2FD:
      case LUAR_IR_CCALL2DF:
      case LUAR_IR_CCALL2FF:
      case LUAR_IR_CCALL2DD:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c) || !valid_slot(t, (int)in->ival)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad ccall2dd");
          return 0;
        }
        break;
      case LUAR_IR_CCALL3IDD:
      case LUAR_IR_CCALL3DID:
      case LUAR_IR_CCALL3DDI:
      case LUAR_IR_CCALL3DD: {
        int a2 = (int)(in->ival & 0xff);
        int a3 = (int)((in->ival >> 8) & 0xff);
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c) || !valid_slot(t, a2) ||
            !valid_slot(t, a3)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad ccall3dd");
          return 0;
        }
        break;
      }
      case LUAR_IR_TGET:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tget");
          return 0;
        }
        break;
      case LUAR_IR_TSET:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tset");
          return 0;
        }
        break;
      case LUAR_IR_FORLOOP:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->a + 1) ||
            !valid_slot(t, in->a + 2)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad forloop");
          return 0;
        }
        break;
      case LUAR_IR_TFORNEXT:
        if (!valid_slot(t, in->a) || in->b == 0 ||
            !valid_slot(t, in->a + 2 + in->b)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tfornext");
          return 0;
        }
        break;
      case LUAR_IR_TFORCSTEP:
        /* The helper mirrors TFORCALL, so the call frame slots a+3..a+5
        ** must be inside the frame in addition to the result slots. */
        if (!valid_slot(t, in->a) || in->b == 0 ||
            !valid_slot(t, in->a + 2 + in->b) ||
            !valid_slot(t, in->a + 5)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad tforcstep");
          return 0;
        }
        break;
      case LUAR_IR_ULOADI:
        if (!valid_slot(t, in->a) || in->ival == 0 || in->nval < 0 ||
            (in->b != 0 && !valid_slot(t, in->c))) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad uloadi");
          return 0;
        }
        break;
      case LUAR_IR_ULOADF:
        if (!valid_slot(t, in->a) || in->ival == 0 || in->nval < 0 ||
            (in->b != 0 && !valid_slot(t, in->c))) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad uloadf");
          return 0;
        }
        break;
      case LUAR_IR_FMUL:
        if (!valid_slot(t, in->a) || !valid_slot(t, in->b) ||
            !valid_slot(t, in->c)) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad fmul");
          return 0;
        }
        break;
      case LUAR_IR_EXIT:
        if (in->a >= t->nexits) {
          if (err != NULL && errlen > 0) snprintf(err, errlen, "bad exit");
          return 0;
        }
        break;
      case LUAR_IR_RET:
        break;
      default:
        if (err != NULL && errlen > 0) snprintf(err, errlen, "bad opcode");
        return 0;
    }
  }
  for (i = 0; i < t->nexits; i++) {
    const LuaR_IRExitState *ex = &t->exits[i];
    if (ex->nslots > t->maxslots || ex->pc < 0) {
      if (err != NULL && errlen > 0) snprintf(err, errlen, "bad exit state");
      return 0;
    }
  }
  return 1;
}

int luar_trace_ir_snapshot (LuaR_IRExitState *ex, int32_t pc, TValue *base,
                            int nslots) {
  int i;
  if (ex == NULL || base == NULL || nslots < 0 || nslots > LUAR_IR_MAX_SLOTS)
    return 0;
  memset(ex, 0, sizeof(*ex));
  ex->pc = pc;
  ex->nslots = (uint8_t)nslots;
  for (i = 0; i < nslots; i++) {
    /* Keep the collectable bit: ttypetag() strips it, and restoring a table
    ** as a bare LUA_VTABLE tag makes the VM treat the slot as non-table. */
    ex->tags[i] = rawtt(&base[i]);
    memcpy(&ex->bits[i], &base[i].value_, sizeof(uint64_t));
  }
  return 1;
}

int luar_trace_ir_restore (const LuaR_IRExitState *ex, TValue *base) {
  int i;
  if (ex == NULL || base == NULL || ex->nslots > LUAR_IR_MAX_SLOTS)
    return 0;
  for (i = 0; i < ex->nslots; i++) {
    memcpy(&base[i].value_, &ex->bits[i], sizeof(uint64_t));
    base[i].tt_ = (lu_byte)ex->tags[i];
  }
  return 1;
}



static int ir_number (TValue *v, double *out);
int64_t luar_trace_fsub (TValue *a, TValue *b, TValue *c) {
  double x, y;
  if (!ir_number(b, &x) || !ir_number(c, &y))
    return 0;
  if (ttisinteger(b) && ttisinteger(c))
    return 0;   /* integer subtraction keeps integer type */
  setfltvalue(a, x - y);
  return 1;
}

int64_t luar_trace_fdivk (TValue *a, TValue *b, double k) {
  double x;
  if (!ir_number(b, &x))
    return 0;
  setfltvalue(a, x / k);
  return 1;
}


static int ir_number (TValue *v, double *out) {
  if (ttisinteger(v)) { *out = (double)ivalue(v); return 1; }
  if (ttisfloat(v)) { *out = fltvalue(v); return 1; }
  return 0;
}

int luar_trace_table_elem_tag (TValue *tv, lua_Integer key) {
  Table *t;
  if (tv == NULL || !ttistable(tv))
    return 0;
  t = (Table *)tv->value_.gc;
  if (t->metatable != NULL || key < 1 || (lua_Unsigned)key > t->asize)
    return 0;
  switch (*getArrTag(t, (unsigned)(key - 1))) {
    case LUA_VNUMINT: return LUAR_IR_TAG_INT;
    case LUA_VNUMFLT: return LUAR_IR_TAG_FLOAT;
    default: return 0;
  }
}


int64_t luar_trace_fadd (TValue *a, TValue *b, TValue *c) {
  double x, y;
  if (!ir_number(b, &x) || !ir_number(c, &y))
    return 0;
  setfltvalue(a, x + y);
  return 1;
}

int64_t luar_trace_fmulk (TValue *a, TValue *b, double k) {
  double x;
  if (!ir_number(b, &x))
    return 0;
  setfltvalue(a, x * k);
  return 1;
}

int64_t luar_trace_tgetf_generic (TValue *tv, lua_Integer key,
                                   double *out) {
  TValue k, res;
  Table *t;
  if (tv == NULL || !ttistable(tv))
    return 0;
  t = (Table *)tv->value_.gc;
  if (t->metatable != NULL)
    return 0;
  if (key >= 1 && (lua_Unsigned)key <= t->asize) {
    unsigned idx = (unsigned)(key - 1);
    if (*getArrTag(t, idx) != LUA_VNUMFLT)
      return 0;
    *out = getArrVal(t, idx)->n;
    return 1;
  }
  setivalue(&k, key);
  if (luaH_get(t, &k, &res) != LUA_VNUMFLT)
    return 0;
  *out = fltvalue(&res);
  return 1;
}


int64_t luar_trace_tget_generic (TValue *tv, lua_Integer key,
                                  int64_t *out) {
  TValue k, res;
  Table *t;
  if (tv == NULL || !ttistable(tv))
    return 0;
  t = (Table *)tv->value_.gc;
  if (key >= 1 && (lua_Unsigned)key <= t->asize) {
    unsigned idx = (unsigned)(key - 1);
    if (*getArrTag(t, idx) != LUA_VNUMINT)
      return 0;
    *out = getArrVal(t, idx)->i;
    return 1;
  }
  setivalue(&k, key);
  if (luaH_get(t, &k, &res) != LUA_VNUMINT)
    return 0;
  *out = ivalue(&res);
  return 1;
}


int64_t luar_trace_uload (lua_State *L, TValue *out, LClosure *expected,
                          int idx) {
  LClosure *cl;
  UpVal *uv;
  if (L == NULL || out == NULL || expected == NULL || idx < 0)
    return 0;
  if (L->ci == NULL || !ttisLclosure(s2v(L->ci->func.p)))
    return 0;
  cl = clLvalue(s2v(L->ci->func.p));
  if (cl != expected || idx >= (int)cl->nupvalues)
    return 0;
  uv = cl->upvals[idx];
  if (uv == NULL || uv->v.p == NULL)
    return 0;
  *out = *uv->v.p;
  return 1;
}


/* LUAR: load upvalue 'idx' of an inlined callee's closure 'cl' into 'out',
** only when the current value is an integer.  Unlike luar_trace_uload
** there is no current-frame check: the closure here is the CGUARDed call
** target, pinned by identity at the call site, not the running frame's
** closure.  Nothing is written on failure, so the exit leaves the stack
** untouched and the interpreter can perform the real call. */
int luar_trace_uload_int (TValue *out, LClosure *cl, int idx,
                          lua_State *L, TValue *funcslot) {
  UpVal *uv;
  TValue *v;
  if (out == NULL || cl == NULL || idx < 0 || idx >= (int)cl->nupvalues)
    goto fail;
  uv = cl->upvals[idx];
  if (uv == NULL || uv->v.p == NULL)
    goto fail;
  v = uv->v.p;
  if (!ttisinteger(v))
    goto fail;
  setivalue(out, ivalue(v));
  return 1;
fail:
  /* A second upvalue may use the argument slot as scratch.  Restore the
  ** closure into the function slot so an exit at the CALL pc can still
  ** perform the original call. */
  if (funcslot != NULL && funcslot != out)
    setclLvalue(L, funcslot, cl);
  return 0;
}


/* LUAR: the float twin of luar_trace_uload_int. */
int luar_trace_uload_float (TValue *out, LClosure *cl, int idx,
                            lua_State *L, TValue *funcslot) {
  UpVal *uv;
  TValue *v;
  if (out == NULL || cl == NULL || idx < 0 || idx >= (int)cl->nupvalues)
    goto fail;
  uv = cl->upvals[idx];
  if (uv == NULL || uv->v.p == NULL)
    goto fail;
  v = uv->v.p;
  if (!ttisfloat(v))
    goto fail;
  setfltvalue(out, fltvalue(v));
  return 1;
fail:
  if (funcslot != NULL && funcslot != out)
    setclLvalue(L, funcslot, cl);
  return 0;
}


/* LUAR: float multiply with Lua's mixed numeric conversion, mirroring
** luar_trace_fadd/fsub.  Both operands must be numbers; a both-integer
** call is rejected so an integer trace keeps the integer type. */
int64_t luar_trace_fmul (TValue *a, TValue *b, TValue *c) {
  double x, y;
  if (!ir_number(b, &x) || !ir_number(c, &y))
    return 0;
  if (ttisinteger(b) && ttisinteger(c))
    return 0;   /* integer multiplication keeps integer type */
  setfltvalue(a, x * y);
  return 1;
}


int64_t luar_trace_tnew (lua_State *L, TValue *out, int asize, int hsize) {
  Table *t;
  if (L == NULL || out == NULL || asize < 0 || hsize < 0)
    return 0;
  t = luaH_new(L);
  sethvalue(L, out, t);   /* anchor before resize can trigger GC */
  if (G(L)->luar_jit != NULL)
    G(L)->luar_jit->ir_alloc_tables++;
  if (asize > 0 || hsize > 0)
    luaH_resize(L, t, (unsigned)asize, (unsigned)hsize);
  return 1;
}


int64_t luar_trace_tgetkf (TValue *tv, TString *key, TValue *out) {
  Table *t;
  TValue v;
  if (tv == NULL || !ttistable(tv) || key == NULL || out == NULL)
    return 0;
  t = (Table *)tv->value_.gc;
  setnilvalue(&v);
  luaH_getstr(t, key, &v);
  if (!ttisfloat(&v))
    return 0;
  setfltvalue(out, fltvalue(&v));
  return 1;
}


static int concat_part (TValue *v, const char **p, char *buf, size_t *len);

int64_t luar_trace_concatn (TValue *base, int a, int n, lua_State *L) {
  const char *p[32];
  char nb[32][LUA_N2SBUFFSZ];
  size_t l[32], len, off;
  char *buf;
  TString *r;
  int i;
  if (base == NULL || L == NULL || a < 0 || n < 2 || n > 32)
    return 0;
  for (i = 0; i < n; i++)
    if (!concat_part(&base[a + i], &p[i], nb[i], &l[i]))
      return 0;
  len = 0;
  for (i = 0; i < n; i++) len += l[i];
  buf = (char *)malloc(len > 0 ? len : 1);
  if (buf == NULL)
    return 0;
  off = 0;
  for (i = 0; i < n; i++) {
    memcpy(buf + off, p[i], l[i]);
    off += l[i];
  }
  r = luaS_newlstr(L, buf, len);
  free(buf);
  setsvalue(L, &base[a], r);
  return 1;
}


static int concat_part (TValue *v, const char **p, char *buf, size_t *len) {
  if (ttisstring(v)) {
    *p = getstr(tsvalue(v));
    *len = tsslen(tsvalue(v));
    return 1;
  }
  if (ttisnumber(v)) {
    *len = luaO_tostringbuff(v, buf);
    *p = buf;
    return 1;
  }
  return 0;
}


int64_t luar_trace_concat3 (TValue *base, int a, lua_State *L) {
  const char *p[3];
  char nb[3][LUA_N2SBUFFSZ];
  size_t l[3], len, off;
  char *buf;
  TString *r;
  int i;
  if (base == NULL || L == NULL || a < 0)
    return 0;
  for (i = 0; i < 3; i++)
    if (!concat_part(&base[a + i], &p[i], nb[i], &l[i]))
      return 0;
  len = l[0] + l[1] + l[2];
  buf = (char *)malloc(len > 0 ? len : 1);
  if (buf == NULL)
    return 0;
  off = 0;
  for (i = 0; i < 3; i++) {
    memcpy(buf + off, p[i], l[i]);
    off += l[i];
  }
  r = luaS_newlstr(L, buf, len);
  free(buf);
  setsvalue(L, &base[a], r);
  return 1;
}


int64_t luar_trace_tlen (TValue *v, TValue *out, lua_State *L) {
  Table *t;
  if (v == NULL || out == NULL || !ttistable(v) || L == NULL)
    return 0;
  t = (Table *)v->value_.gc;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_LEN))
    return 0;
  setivalue(out, (lua_Integer)luaH_getn(L, t));
  return 1;
}


int64_t luar_trace_kbool (TValue *out, int b) {
  if (out == NULL)
    return 0;
  settt_(out, b != 0 ? LUA_VTRUE : LUA_VFALSE);
  return 1;
}


int64_t luar_trace_kstr (TValue *out, TString *s, lua_State *L) {
  if (out == NULL || s == NULL || L == NULL)
    return 0;
  setsvalue(L, out, s);
  return 1;
}


int64_t luar_trace_faddk (TValue *out, TValue *src, double k) {
  double x;
  if (out == NULL || src == NULL)
    return 0;
  if (ttisfloat(src)) x = fltvalue(src);
  else if (ttisinteger(src)) x = (double)ivalue(src);
  else return 0;
  setfltvalue(out, x + k);
  return 1;
}


int64_t luar_trace_strlen (TValue *v, TValue *out) {
  if (v == NULL || out == NULL || !ttisstring(v))
    return 0;
  setivalue(out, (lua_Integer)tsslen(tsvalue(v)));
  return 1;
}


int64_t luar_trace_concat2 (TValue *base, int a, lua_State *L) {
  TString *r;
  const char *p1, *p2;
  char n1[LUA_N2SBUFFSZ], n2[LUA_N2SBUFFSZ];
  size_t l1, l2, len;
  char *buf;
  if (base == NULL || L == NULL || a < 0)
    return 0;
  if (ttisstring(&base[a])) {
    p1 = getstr(tsvalue(&base[a]));
    l1 = tsslen(tsvalue(&base[a]));
  }
  else if (ttisnumber(&base[a])) {
    l1 = luaO_tostringbuff(&base[a], n1);
    p1 = n1;
  }
  else
    return 0;
  if (ttisstring(&base[a + 1])) {
    p2 = getstr(tsvalue(&base[a + 1]));
    l2 = tsslen(tsvalue(&base[a + 1]));
  }
  else if (ttisnumber(&base[a + 1])) {
    l2 = luaO_tostringbuff(&base[a + 1], n2);
    p2 = n2;
  }
  else
    return 0;
  len = l1 + l2;
  buf = (char *)malloc(len > 0 ? len : 1);
  if (buf == NULL)
    return 0;
  memcpy(buf, p1, l1);
  memcpy(buf + l1, p2, l2);
  r = luaS_newlstr(L, buf, len);
  free(buf);
  setsvalue(L, &base[a], r);
  return 1;
}


int64_t luar_trace_tgetkt (TValue *tv, TString *key, TValue *out) {
  Table *t; TValue v;
  if (tv == NULL || !ttistable(tv) || key == NULL || out == NULL)
    return 0;
  t = (Table *)tv->value_.gc;
  setnilvalue(&v);
  luaH_getstr(t, key, &v);
  if (!ttistable(&v))
    return 0;
  *out = v;
  return 1;
}


int64_t luar_trace_tgetkb (TValue *tv, TString *key, TValue *out) {
  Table *t; TValue v;
  if (tv == NULL || !ttistable(tv) || key == NULL || out == NULL)
    return 0;
  t = (Table *)tv->value_.gc;
  setnilvalue(&v);
  luaH_getstr(t, key, &v);
  if (!ttisboolean(&v))
    return 0;
  *out = v;
  return 1;
}


int64_t luar_trace_tgetks (TValue *tv, TString *key, TValue *out) {
  Table *t;
  TValue v;
  if (tv == NULL || !ttistable(tv) || key == NULL || out == NULL)
    return 0;
  t = (Table *)tv->value_.gc;
  setnilvalue(&v);
  luaH_getstr(t, key, &v);
  if (!ttisstring(&v))
    return 0;
  *out = v;
  return 1;
}


/* Constant-key stores must honor __newindex for an absent field.  An
** existing raw field bypasses the metamethod exactly like the interpreter;
** an absent one exits so the interpreter can run it. */
static int tset_string_allowed (Table *t, TString *key) {
  TValue old;
  lu_byte tag = luaH_getstr(t, key, &old);
  if ((tagisempty(tag) || ttisnil(&old)) &&
      t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  return 1;
}


static int tset_int_allowed (Table *t, lua_Integer key) {
  TValue old;
  lu_byte tag = luaH_getint(t, key, &old);
  if ((tagisempty(tag) || ttisnil(&old)) &&
      t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  return 1;
}


TValue *luar_trace_tsetkk (TValue *tv, TString *key, lua_Integer val,
                           lua_State *L) {
  Table *t;
  TValue k, v;
  if (tv == NULL || !ttistable(tv) || key == NULL || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  setivalue(&v, val);
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetkks (TValue *tv, TString *key, uint64_t bits,
                            lua_State *L) {
  Table *t;
  TValue k, v;
  TString *vs;
  if (tv == NULL || !ttistable(tv) || key == NULL || L == NULL)
    return NULL;
  memcpy(&vs, &bits, sizeof(vs));
  if (vs == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  setsvalue(L, &v, vs);
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetkkf (TValue *tv, TString *key, uint64_t bits,
                            lua_State *L) {
  Table *t;
  TValue k, v;
  double d;
  if (tv == NULL || !ttistable(tv) || key == NULL || L == NULL)
    return NULL;
  memcpy(&d, &bits, sizeof(d));
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  setfltvalue(&v, d);
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetdynkb (TValue *tv, TValue *key, int b,
                                  lua_State *L) {
  Table *t; TValue k, val;
  if (tv == NULL || !ttistable(tv) || key == NULL || L == NULL)
    return NULL;
  if (!ttisstring(key) && !ttisinteger(key))
    return NULL;
  t = (Table *)tv->value_.gc;
  if (t->metatable != NULL)
    return NULL;
  k = *key;
  settt_(&val, b != 0 ? LUA_VTRUE : LUA_VFALSE);
  luaH_set(L, t, &k, &val);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetdynki (TValue *tv, TValue *key, int64_t v,
                                  lua_State *L) {
  Table *t; TValue k, val;
  if (tv == NULL || !ttistable(tv) || key == NULL || L == NULL)
    return NULL;
  if (!ttisstring(key) && !ttisinteger(key))
    return NULL;
  t = (Table *)tv->value_.gc;
  if (t->metatable != NULL)
    return NULL;
  k = *key;
  setivalue(&val, (lua_Integer)v);
  luaH_set(L, t, &k, &val);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetdynks (TValue *tv, TValue *key, TString *s,
                                  lua_State *L) {
  Table *t; TValue k, val;
  if (tv == NULL || !ttistable(tv) || key == NULL || s == NULL || L == NULL)
    return NULL;
  if (!ttisstring(key) && !ttisinteger(key))
    return NULL;
  t = (Table *)tv->value_.gc;
  if (t->metatable != NULL)
    return NULL;
  k = *key;
  setsvalue(L, &val, s);
  luaH_set(L, t, &k, &val);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetdynkf (TValue *tv, TValue *key, double v,
                                 lua_State *L) {
  Table *t; TValue k, val;
  if (tv == NULL || !ttistable(tv) || key == NULL || L == NULL)
    return NULL;
  if (!ttisstring(key) && !ttisinteger(key))
    return NULL;
  t = (Table *)tv->value_.gc;
  if (t->metatable != NULL)
    return NULL;
  k = *key;
  setfltvalue(&val, v);
  luaH_set(L, t, &k, &val);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetdyn (TValue *tv, TValue *key, TValue *val,
                            lua_State *L) {
  Table *t;
  TValue k, v;
  if (tv == NULL || !ttistable(tv) || key == NULL || val == NULL ||
      ttisnil(val) || L == NULL)
    return NULL;
  if (!ttisstring(key) && !ttisinteger(key))
    return NULL;
  t = (Table *)tv->value_.gc;
  if (t->metatable != NULL)
    return NULL;
  k = *key;
  v = *val;
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


int64_t luar_trace_tsetupki (int idx, TString *key, int64_t v,
                                lua_State *L) {
  LClosure *cl;
  TValue *uv;
  Table *t;
  TValue k, val;
  if (L == NULL || key == NULL || idx < 0)
    return 0;
  if (!ttisLclosure(s2v(L->ci->func.p)))
    return 0;
  cl = clLvalue(s2v(L->ci->func.p));
  if (idx >= (int)cl->nupvalues || cl->upvals[idx] == NULL ||
      cl->upvals[idx]->v.p == NULL)
    return 0;
  uv = cl->upvals[idx]->v.p;
  if (!ttistable(uv))
    return 0;
  t = (Table *)uv->value_.gc;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  setsvalue(L, &k, key);
  setivalue(&val, (lua_Integer)v);
  luaH_set(L, t, &k, &val);
  return 1;
}


int64_t luar_trace_tsetupks (int idx, TString *key, TString *v,
                                lua_State *L) {
  LClosure *cl; TValue *uv; Table *t; TValue k, val;
  if (L == NULL || key == NULL || v == NULL || idx < 0) return 0;
  if (!ttisLclosure(s2v(L->ci->func.p))) return 0;
  cl = clLvalue(s2v(L->ci->func.p));
  if (idx >= (int)cl->nupvalues || cl->upvals[idx] == NULL ||
      cl->upvals[idx]->v.p == NULL) return 0;
  uv = cl->upvals[idx]->v.p;
  if (!ttistable(uv)) return 0;
  t = (Table *)uv->value_.gc;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  setsvalue(L, &k, key);
  setsvalue(L, &val, v);
  luaH_set(L, t, &k, &val);
  return 1;
}


int64_t luar_trace_tsetupkb (int idx, TString *key, int b,
                                lua_State *L) {
  LClosure *cl; TValue *uv; Table *t; TValue k, val;
  if (L == NULL || key == NULL || idx < 0) return 0;
  if (!ttisLclosure(s2v(L->ci->func.p))) return 0;
  cl = clLvalue(s2v(L->ci->func.p));
  if (idx >= (int)cl->nupvalues || cl->upvals[idx] == NULL ||
      cl->upvals[idx]->v.p == NULL) return 0;
  uv = cl->upvals[idx]->v.p;
  if (!ttistable(uv)) return 0;
  t = (Table *)uv->value_.gc;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  setsvalue(L, &k, key);
  settt_(&val, b != 0 ? LUA_VTRUE : LUA_VFALSE);
  luaH_set(L, t, &k, &val);
  return 1;
}


int64_t luar_trace_tsetupv (int idx, TString *key, TValue *val,
                                lua_State *L) {
  LClosure *cl; TValue *uv; Table *t; TValue k, v;
  if (L == NULL || key == NULL || val == NULL || ttisnil(val) || idx < 0)
    return 0;
  if (!ttisLclosure(s2v(L->ci->func.p))) return 0;
  cl = clLvalue(s2v(L->ci->func.p));
  if (idx >= (int)cl->nupvalues || cl->upvals[idx] == NULL ||
      cl->upvals[idx]->v.p == NULL) return 0;
  uv = cl->upvals[idx]->v.p;
  if (!ttistable(uv)) return 0;
  t = (Table *)uv->value_.gc;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  setsvalue(L, &k, key);
  v = *val;
  luaH_set(L, t, &k, &v);
  return 1;
}


int64_t luar_trace_tsetupt (int idx, TString *key, TValue *val,
                                lua_State *L) {
  LClosure *cl; TValue *uv; Table *t; TValue k, v;
  if (L == NULL || key == NULL || val == NULL || !ttistable(val) || idx < 0)
    return 0;
  if (!ttisLclosure(s2v(L->ci->func.p))) return 0;
  cl = clLvalue(s2v(L->ci->func.p));
  if (idx >= (int)cl->nupvalues || cl->upvals[idx] == NULL ||
      cl->upvals[idx]->v.p == NULL) return 0;
  uv = cl->upvals[idx]->v.p;
  if (!ttistable(uv)) return 0;
  t = (Table *)uv->value_.gc;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  setsvalue(L, &k, key);
  v = *val;
  luaH_set(L, t, &k, &v);
  return 1;
}


int64_t luar_trace_tsetupkn (int idx, TString *key, lua_State *L) {
  LClosure *cl; TValue *uv; Table *t; TValue k, v;
  if (L == NULL || key == NULL || idx < 0) return 0;
  if (!ttisLclosure(s2v(L->ci->func.p))) return 0;
  cl = clLvalue(s2v(L->ci->func.p));
  if (idx >= (int)cl->nupvalues || cl->upvals[idx] == NULL ||
      cl->upvals[idx]->v.p == NULL) return 0;
  uv = cl->upvals[idx]->v.p;
  if (!ttistable(uv)) return 0;
  t = (Table *)uv->value_.gc;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  setsvalue(L, &k, key);
  setnilvalue(&v);
  luaH_set(L, t, &k, &v);
  return 1;
}


int64_t luar_trace_itof (TValue *out, TValue *in) {
  if (out == NULL || in == NULL)
    return 0;
  if (ttisinteger(in)) {
    setfltvalue(out, (double)ivalue(in));
    return 1;
  }
  if (ttisfloat(in)) {
    *out = *in;
    return 1;
  }
  return 0;
}


int64_t luar_trace_tsetupkf (int idx, TString *key, double v,
                                lua_State *L) {
  LClosure *cl;
  TValue *uv;
  Table *t;
  TValue k, val;
  if (L == NULL || key == NULL || idx < 0)
    return 0;
  if (!ttisLclosure(s2v(L->ci->func.p)))
    return 0;
  cl = clLvalue(s2v(L->ci->func.p));
  if (idx >= (int)cl->nupvalues || cl->upvals[idx] == NULL ||
      cl->upvals[idx]->v.p == NULL)
    return 0;
  uv = cl->upvals[idx]->v.p;
  if (!ttistable(uv))
    return 0;
  t = (Table *)uv->value_.gc;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return 0;
  setsvalue(L, &k, key);
  setfltvalue(&val, v);
  luaH_set(L, t, &k, &val);
  return 1;
}


TValue *luar_trace_tsetkdb (TValue *tv, TString *key, TValue *val,
                            lua_State *L) {
  Table *t;
  TValue k, v;
  if (tv == NULL || !ttistable(tv) || key == NULL || val == NULL ||
      !ttisboolean(val) || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  v = *val;
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetkb (TValue *tv, TString *key, int b, lua_State *L) {
  Table *t;
  TValue k, v;
  if (tv == NULL || !ttistable(tv) || key == NULL || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  settt_(&v, b != 0 ? LUA_VTRUE : LUA_VFALSE);
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetkt (TValue *tv, TString *key, TValue *val,
                           lua_State *L) {
  Table *t;
  TValue k, v;
  if (tv == NULL || !ttistable(tv) || key == NULL || val == NULL ||
      !ttistable(val) || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  v = *val;
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetks (TValue *tv, TString *key, TValue *val,
                           lua_State *L) {
  Table *t;
  TValue k, v;
  if (tv == NULL || !ttistable(tv) || key == NULL || val == NULL ||
      !ttisstring(val) || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  v = *val;
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetkf (TValue *tv, TString *key, TValue *val,
                           lua_State *L) {
  Table *t;
  TValue k, v;
  if (tv == NULL || !ttistable(tv) || key == NULL || val == NULL ||
      !ttisfloat(val) || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  v = *val;
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetib (TValue *tv, lua_Integer key, TValue *val,
                           lua_State *L) {
  Table *t;
  TValue v;
  if (tv == NULL || !ttistable(tv) || val == NULL || !ttisboolean(val) ||
      key < 1 || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_int_allowed(t, key))
    return NULL;
  v = *val;
  luaH_setint(L, t, key, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetit (TValue *tv, lua_Integer key, TValue *val,
                           lua_State *L) {
  Table *t;
  TValue v;
  if (tv == NULL || !ttistable(tv) || val == NULL || !ttistable(val) ||
      key < 1 || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_int_allowed(t, key))
    return NULL;
  v = *val;
  luaH_setint(L, t, key, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetif (TValue *tv, lua_Integer key, TValue *val,
                           lua_State *L) {
  Table *t;
  TValue v;
  if (tv == NULL || !ttistable(tv) || val == NULL || !ttisfloat(val) ||
      key < 1 || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_int_allowed(t, key))
    return NULL;
  v = *val;
  luaH_setint(L, t, key, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tsetis (TValue *tv, lua_Integer key, TValue *val,
                           lua_State *L) {
  Table *t;
  TValue v;
  if (tv == NULL || !ttistable(tv) || val == NULL || !ttisstring(val) ||
      key < 1 || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_int_allowed(t, key))
    return NULL;
  v = *val;
  luaH_setint(L, t, key, &v);
  return (TValue *)(L->ci->func.p + 1);
}


TValue *luar_trace_tseti (TValue *tv, lua_Integer key, TValue *val,
                          lua_State *L) {
  return luar_trace_tset_insert(tv, key, val, L);
}


TValue *luar_trace_tset_insert (TValue *tv, lua_Integer key, TValue *val,
                                lua_State *L) {
  Table *t;
  TValue old, v;
  lu_byte tag;
  if (tv == NULL || !ttistable(tv) || val == NULL || !ttisinteger(val) ||
      key < 1 || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if ((lua_Unsigned)key <= t->asize) {
    if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX) &&
        tagisempty(*getArrTag(t, (unsigned)(key - 1))))
      return NULL;
    *getArrTag(t, (unsigned)(key - 1)) = LUA_VNUMINT;
    getArrVal(t, (unsigned)(key - 1))->i = ivalue(val);
    return (TValue *)(L->ci->func.p + 1);
  }
  tag = luaH_getint(t, key, &old);
  if (!tagisempty(tag) && !ttisnil(&old)) {
    v = *val;
    luaH_setint(L, t, key, &v);
    return (TValue *)(L->ci->func.p + 1);
  }
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX))
    return NULL;   /* absent key: __newindex owns the write */
  v = *val;
  luaH_setint(L, t, key, &v);   /* may grow/rehash and move the stack */
  return (TValue *)(L->ci->func.p + 1);
}


int64_t luar_trace_tgeti (TValue *tv, lua_Integer key, TValue *out) {
  Table *t;
  TValue v;
  if (tv == NULL || !ttistable(tv) || out == NULL || key < 1)
    return 0;
  t = (Table *)tv->value_.gc;
  if ((lua_Unsigned)key <= t->asize &&
      *getArrTag(t, (unsigned)(key - 1)) == LUA_VNUMINT) {
    setivalue(out, getArrVal(t, (unsigned)(key - 1))->i);
    return 1;
  }
  setnilvalue(&v);
  (void)luaH_getint(t, key, &v);
  if (!ttisinteger(&v))
    return 0;
  setivalue(out, ivalue(&v));
  return 1;
}


TValue *luar_trace_tsetk (TValue *tv, TString *key, TValue *val,
                          lua_State *L) {
  Table *t;
  TValue k, v;
  if (tv == NULL || !ttistable(tv) || key == NULL || val == NULL ||
      !ttisinteger(val) || L == NULL)
    return NULL;
  t = (Table *)tv->value_.gc;
  if (!tset_string_allowed(t, key))
    return NULL;
  setsvalue(L, &k, key);
  v = *val;
  luaH_set(L, t, &k, &v);
  return (TValue *)(L->ci->func.p + 1);
}


int64_t luar_trace_tgetk (TValue *tv, TString *key, TValue *out) {
  Table *t;
  TValue v;
  if (tv == NULL || !ttistable(tv) || key == NULL || out == NULL)
    return 0;
  t = (Table *)tv->value_.gc;
  setnilvalue(&v);
  luaH_getstr(t, key, &v);
  if (!ttisinteger(&v))
    return 0;
  setivalue(out, ivalue(&v));
  return 1;
}


int64_t luar_trace_tset_hash (TValue *tv, lua_Integer key, TValue *val) {
  Table *t;
  TValue old;
  lu_byte tag;
  if (tv == NULL || !ttistable(tv) || val == NULL || !ttisinteger(val))
    return 0;
  t = (Table *)tv->value_.gc;
  if (key < 1)
    return 0;
  if ((lua_Unsigned)key <= t->asize)
    return luar_trace_tset_int(tv, key, val);
  tag = luaH_getint(t, key, &old);
  if (tagisempty(tag) || ttisnil(&old))
    return 0;   /* absent cells may grow/rehash: interpreter handles */
  luaH_setint(NULL, t, key, val);   /* existing cell, no allocation */
  return 1;
}


int64_t luar_trace_tset_int (TValue *tv, lua_Integer key, TValue *val) {
  Table *t;
  if (tv == NULL || !ttistable(tv) || val == NULL || !ttisinteger(val))
    return 0;
  t = (Table *)tv->value_.gc;
  if (key < 1 || (lua_Unsigned)key > t->asize)
    return 0;
  if (t->metatable != NULL && !checknoTM(t->metatable, TM_NEWINDEX) &&
      tagisempty(*getArrTag(t, (unsigned)(key - 1))))
    return 0;
  *getArrTag(t, (unsigned)(key - 1)) = LUA_VNUMINT;
  getArrVal(t, (unsigned)(key - 1))->i = ivalue(val);
  return 1;
}


int64_t luar_trace_tget_int (TValue *tv, lua_Integer key, int64_t *out) {
  Table *t;
  if (tv == NULL || !ttistable(tv))
    return 0;
  t = (Table *)tv->value_.gc;
  if (key < 1 || (lua_Unsigned)key > t->asize)
    return 0;
  if (*getArrTag(t, (unsigned)(key - 1)) != LUA_VNUMINT)
    return 0;
  *out = getArrVal(t, (unsigned)(key - 1))->i;
  return 1;
}


static int record_loop (Proto *p, int start, int backedge, TValue *base,
                        lua_State *L, LuaR_TraceIR *t, int partial,
                        int *callpc, int suffix);

int luar_trace_record_loop (Proto *p, int start, int backedge, TValue *base,
                            lua_State *L, LuaR_TraceIR *t) {
  return record_loop(p, start, backedge, base, L, t, 0, NULL, 0);
}

int luar_trace_record_call_prefix (Proto *p, int start, int backedge,
                                   TValue *base, lua_State *L,
                                   LuaR_TraceIR *t, int *callpc) {
  return record_loop(p, start, backedge, base, L, t, 1, callpc, 0);
}

int luar_trace_record_suffix (Proto *p, int start, int backedge,
                              TValue *base, lua_State *L, LuaR_TraceIR *t) {
  return record_loop(p, start, backedge, base, L, t, 0, NULL, 1);
}


static int abstract_tag (const TValue *v) {
  if (ttisinteger(v)) return LUAR_IR_TAG_INT;
  if (ttisfloat(v)) return LUAR_IR_TAG_FLOAT;
  if (ttistable(v)) return LUAR_IR_TAG_TABLE;
  if (ttisstring(v) && tsslen(tsvalue(v)) <= LUAI_MAXSHORTLEN)
    return LUAR_IR_TAG_STRING;
  return LUAR_IR_TAG_OTHER;
}


int luar_trace_ir_guards_match (const LuaR_TraceIR *t, TValue *base) {
  int i;
  if (t == NULL || base == NULL)
    return 0;
  for (i = 0; i < t->nins; i++) {
    const LuaR_IRIns *in = &t->ins[i];
    if (in->kind == LUAR_IR_GUARD &&
        abstract_tag(&base[in->a]) != in->b)
      return 0;
  }
  return 1;
}


int luar_trace_ir_analyze (LuaR_TraceIR *t, char *err, size_t errlen) {
  uint8_t kind[LUAR_IR_MAX_SLOTS];
  int i;
  if (t == NULL || !luar_trace_ir_verify(t, err, errlen))
    return 0;
  memset(kind, 0, sizeof(kind));
  for (i = 0; i < t->nins; i++) {
    const LuaR_IRIns *in = &t->ins[i];
    switch (in->kind) {
      case LUAR_IR_KINT:
      case LUAR_IR_LOADI:
        kind[in->a] = 1;
        break;
      case LUAR_IR_LOADF:
        kind[in->a] = 2;
        break;
      case LUAR_IR_SLOAD:
        kind[in->a] = kind[in->b];
        break;
      case LUAR_IR_ULOAD:
        kind[in->a] = 0;
        break;
      case LUAR_IR_ADDI:
      case LUAR_IR_ADDK:
      case LUAR_IR_SUBK:
      case LUAR_IR_MODK:
      case LUAR_IR_IDIVK:
      case LUAR_IR_ADD:
      case LUAR_IR_SUB:
      case LUAR_IR_MUL:
      case LUAR_IR_DIV:
        kind[in->a] = 1;
        break;
      case LUAR_IR_MULK:
        kind[in->a] = in->kfloat ? 2 : 1;
        break;
      case LUAR_IR_DIVK:
        kind[in->a] = 2;   /* Lua '/' always produces a float */
        break;
      case LUAR_IR_TGET:
      case LUAR_IR_TSET:
        kind[in->a] = 0;
        break;
      case LUAR_IR_TGETF:
      case LUAR_IR_FMULK:
      case LUAR_IR_FADD:
      case LUAR_IR_FSUB:
      case LUAR_IR_FDIVK:
        kind[in->a] = 2;
        break;
      case LUAR_IR_CCALL0D:
        kind[in->a] = 2;
        break;
      case LUAR_IR_CCALL1I:
        kind[in->a] = 1;
        break;
      case LUAR_IR_CCALL1DI:
        kind[in->a] = 2;
        break;
      case LUAR_IR_CCALL1DD:
      case LUAR_IR_CCALL1FF:
        kind[in->a] = 2;
        break;
      case LUAR_IR_CCALL2DD:
      case LUAR_IR_CCALL2FF:
      case LUAR_IR_CCALL2DI:
      case LUAR_IR_CCALL2ID:
      case LUAR_IR_CCALL2FI:
      case LUAR_IR_CCALL2IF:
      case LUAR_IR_CCALL2FD:
      case LUAR_IR_CCALL2DF:
        kind[in->a] = 2;
        break;
      case LUAR_IR_CCALL2II:
        kind[in->a] = 1;
        break;
      case LUAR_IR_TGETK:
      case LUAR_IR_TGETI:
        kind[in->a] = 1;
        break;
      case LUAR_IR_TNEW:
        kind[in->a] = 3;
        break;
      case LUAR_IR_CCALL3DD:
      case LUAR_IR_CCALL3DDI:
      case LUAR_IR_CCALL3DID:
      case LUAR_IR_CCALL3IDD:
        kind[in->a] = 2;
        break;
      default:
        break;
    }
  }
  return 1;
}


int luar_trace_ir_link (LuaR_TraceIR *t, int parent_depth, int root_start) {
  int depth;
  if (t == NULL || root_start < 0)
    return 0;
  depth = parent_depth + 1;
  if (depth > LUAR_IR_MAX_DEPTH)
    return 0;
  t->depth = depth;
  /* A side trace that resumes exactly at the loop target is a cycle; the
  ** linker may reuse the root trace instead of compiling another level. */
  return (t->startpc == root_start) ? 2 : 1;
}


static int ir_tag (const TValue *v) {
  if (ttisinteger(v)) return LUAR_IR_TAG_INT;
  if (ttisfloat(v)) return LUAR_IR_TAG_FLOAT;
  if (ttistable(v)) return LUAR_IR_TAG_TABLE;
  if (ttisstring(v) && tsslen(tsvalue(v)) <= LUAI_MAXSHORTLEN)
    return LUAR_IR_TAG_STRING;
  if (ttisfulluserdata(v))
    return LUAR_IR_TAG_USERDATA;
  return LUAR_IR_TAG_OTHER;
}


static int inline_leaf_call (LuaR_TraceIR *t, int a, TValue *fn,
                              int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1;
  int rb, ra, k;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || fp->sizecode < 2 || isvararg(fp) ||
      cl->nupvalues != 0 || fp->maxstacksize < 2 || fp->numparams != 1)
    return 0;
  i0 = fp->code[0];
  k = 1;
  while (k < fp->sizecode) {
    int op = GET_OPCODE(fp->code[k]);
    if (op != OP_MMBIN && op != OP_MMBINI && op != OP_MMBINK)
      break;
    k++;
  }
  if (k >= fp->sizecode)
    return 0;
  i1 = fp->code[k];
  if (GET_OPCODE(i1) != OP_RETURN1)
    return 0;
  ra = GETARG_A(i1);
  rb = GETARG_B(i0);
  if (ra != 1 || rb != 0)
    return 0;
  switch (GET_OPCODE(i0)) {
    case OP_MULK:
    case OP_ADDK:
    case OP_SUBK: {
      TValue *kv;
      k = GETARG_C(i0);
      if (k < 0 || k >= fp->sizek)
        return 0;
      kv = &fp->k[k];
      if (!ttisinteger(kv))
        return 0;
      {
        LuaR_IRIns in;
        memset(&in, 0, sizeof(in));
        in.kind = GET_OPCODE(i0) == OP_MULK ? LUAR_IR_MULK :
                  GET_OPCODE(i0) == OP_ADDK ? LUAR_IR_ADDK : LUAR_IR_SUBK;
        in.a = (uint8_t)a;
        in.b = (uint8_t)(a + 1);
        in.ival = ivalue(kv);
        in.nval = (double)in.ival;
        in.pc = pc;
        return luar_trace_ir_emit(t, &in);
      }
    }
    case OP_ADDI: {
      LuaR_IRIns in;
      memset(&in, 0, sizeof(in));
      in.kind = LUAR_IR_ADDI;
      in.a = (uint8_t)a;
      in.b = (uint8_t)(a + 1);
      in.ival = GETARG_sC(i0);
      in.pc = pc;
      return luar_trace_ir_emit(t, &in);
    }
    default:
      return 0;
  }
}


static int inline_leaf_call2 (LuaR_TraceIR *t, int a, TValue *fn,
                               int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1;
  int ra, k;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || fp->sizecode < 2 || isvararg(fp) ||
      cl->nupvalues != 0 || fp->maxstacksize < 3 || fp->numparams != 2)
    return 0;
  i0 = fp->code[0];
  k = 1;
  while (k < fp->sizecode) {
    int op = GET_OPCODE(fp->code[k]);
    if (op != OP_MMBIN && op != OP_MMBINI && op != OP_MMBINK)
      break;
    k++;
  }
  if (k >= fp->sizecode)
    return 0;
  i1 = fp->code[k];
  if (GET_OPCODE(i1) != OP_RETURN1)
    return 0;
  ra = GETARG_A(i1);
  if (ra != GETARG_A(i0) || GETARG_B(i0) != 0 || GETARG_C(i0) != 1)
    return 0;
  switch (GET_OPCODE(i0)) {
    case OP_ADD:
    case OP_SUB:
    case OP_MUL: {
      LuaR_IRIns in;
      memset(&in, 0, sizeof(in));
      in.kind = GET_OPCODE(i0) == OP_ADD ? LUAR_IR_ADD :
                GET_OPCODE(i0) == OP_SUB ? LUAR_IR_SUB : LUAR_IR_MUL;
      in.a = (uint8_t)a;
      in.b = (uint8_t)(a + 1);
      in.c = (uint8_t)(a + 2);
      in.pc = pc;
      return luar_trace_ir_emit(t, &in);
    }
    default:
      return 0;
  }
}


/* LUAR: two float-argument leaf body x OP y (no upvalues).  The caller
** guards both argument slots as floats; the result is float. */
static int inline_leaf_call2f (LuaR_TraceIR *t, int a, TValue *fn, int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1;
  int k;
  if (!ttisLclosure(fn)) return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || fp->sizecode < 2 || isvararg(fp) ||
      cl->nupvalues != 0 || fp->maxstacksize < 3 || fp->numparams != 2)
    return 0;
  i0 = fp->code[0];
  k = 1;
  while (k < fp->sizecode) {
    int op = GET_OPCODE(fp->code[k]);
    if (op != OP_MMBIN && op != OP_MMBINI && op != OP_MMBINK) break;
    k++;
  }
  if (k >= fp->sizecode) return 0;
  i1 = fp->code[k];
  if (GET_OPCODE(i1) != OP_RETURN1 ||
      GETARG_A(i1) != GETARG_A(i0) ||
      GETARG_B(i0) != 0 || GETARG_C(i0) != 1)
    return 0;
  {
    LuaR_IRIns in;
    memset(&in, 0, sizeof(in));
    if (GET_OPCODE(i0) == OP_ADD)
      in.kind = LUAR_IR_FADD;
    else if (GET_OPCODE(i0) == OP_SUB)
      in.kind = LUAR_IR_FSUB;
    else if (GET_OPCODE(i0) == OP_MUL)
      in.kind = LUAR_IR_FMUL;
    else
      return 0;
    in.a = (uint8_t)a;
    in.b = (uint8_t)(a + 1); in.c = (uint8_t)(a + 2); in.pc = pc;
    return luar_trace_ir_emit(t, &in);
  }
}


/* LUAR: one-parameter Lua closure whose body is one or two chained
** arithmetic ops over the parameter, one captured numeric upvalue and
** integer constants, e.g. 'function (x) return x * k + 3 end'.
** Bytecode shape: GETUPVAL first, then up to two ADD/SUB/MUL/ADDI/ADDK/
** SUBK/MULK ops whose destination is the GETUPVAL temp and whose operands
** are the param (R0), the running temp and constants, and a RETURN1 of the
** temp.  The closure identity is CGUARDed by the caller.  The upvalue is
** loaded through LUAR_IR_ULOADI/ULOADF into the function slot itself: that
** slot is dead after the CGUARD (the interpreter's own poscall overwrites
** it with the result), and the load writes nothing when the current value
** has the wrong number flavour, so a failing load exits at the CALL pc
** with the slot intact for the interpreter's generic call.  The fallible
** load is always emitted before any stack write, keeping every later exit
** interpreter-consistent.  A same-tag mutation of the upvalue stays native
** because the load re-reads it every iteration.  A float upvalue uses the
** FADD/FSUB/FMUL helpers (and FADDI/FMULK for constants), which apply
** Lua's mixed numeric conversion to the guarded integer argument.  Wider
** bodies (two upvalues, a temp that is not the GETUPVAL slot, branches,
** nested calls) stay on the existing fallbacks. */
static int inline_leaf_call_uv (LuaR_TraceIR *t, int a, TValue *fn,
                                int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction guv, ret;
  Instruction arith[2];
  int narith = 0, usesuv = 0;
  int uvdst, uvidx, i, n, uvfloat;
  TValue *uv;
  LuaR_IRIns in;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 1 || fp->maxstacksize < 2)
    return 0;
  n = fp->sizecode;
  if (n < 4 || n > 8)
    return 0;
  guv = fp->code[0];
  if (GET_OPCODE(guv) != OP_GETUPVAL)
    return 0;
  uvdst = GETARG_A(guv);
  uvidx = GETARG_B(guv);
  if (uvdst < 1 || uvdst >= (int)fp->maxstacksize || uvidx < 0 ||
      uvidx >= (int)cl->nupvalues || cl->upvals[uvidx] == NULL ||
      cl->upvals[uvidx]->v.p == NULL)
    return 0;
  uv = cl->upvals[uvidx]->v.p;
  if (!ttisinteger(uv) && !ttisfloat(uv))
    return 0;   /* only integer and float upvalues are inlined */
  uvfloat = ttisfloat(uv);
  i = 1;
  while (i < n && narith < 2) {
    Instruction ai = fp->code[i];
    int op = GET_OPCODE(ai);
    int ob, oc = 0;
    if (op == OP_MMBIN || op == OP_MMBINI || op == OP_MMBINK) {
      i++;
      continue;
    }
    if (op == OP_RETURN1)
      break;
    if (op != OP_ADD && op != OP_SUB && op != OP_MUL &&
        op != OP_ADDK && op != OP_SUBK && op != OP_MULK &&
        op != OP_ADDI)
      return 0;
    if (GETARG_A(ai) != uvdst)
      return 0;   /* the running value stays in the GETUPVAL temp */
    ob = GETARG_B(ai);
    if (ob != 0 && ob != uvdst)
      return 0;
    if (ob == uvdst)
      usesuv = 1;
    if (op == OP_ADD || op == OP_SUB || op == OP_MUL) {
      oc = GETARG_C(ai);
      if (oc != 0 && oc != uvdst)
        return 0;
      if (oc == uvdst)
        usesuv = 1;
    }
    else if (op == OP_ADDI) {
      /* small integer immediate; always fine */
    }
    else {
      int kk = GETARG_C(ai);
      if (kk < 0 || kk >= fp->sizek || !ttisinteger(&fp->k[kk]))
        return 0;   /* integer constants only */
    }
    arith[narith++] = ai;
    i++;
  }
  /* skip the MMBIN fallback markers between the last arithmetic op and
  ** the RETURN1 */
  while (i < n) {
    int mop = GET_OPCODE(fp->code[i]);
    if (mop != OP_MMBIN && mop != OP_MMBINI && mop != OP_MMBINK)
      break;
    i++;
  }
  if (narith < 1 || !usesuv || i >= n)
    return 0;
  ret = fp->code[i];
  if (GET_OPCODE(ret) != OP_RETURN1 || GETARG_A(ret) != uvdst)
    return 0;
  memset(&in, 0, sizeof(in));
  in.kind = uvfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI;
  in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl;
  in.nval = (double)uvidx;
  in.pc = pc;
  if (!luar_trace_ir_emit(t, &in))
    return 0;
  for (i = 0; i < narith; i++) {
    Instruction ai = arith[i];
    int op = GET_OPCODE(ai);
    int ob = GETARG_B(ai), oc = GETARG_C(ai);
    memset(&in, 0, sizeof(in));
    in.a = (uint8_t)a;
    in.b = (uint8_t)(ob == 0 ? a + 1 : a);
    in.pc = pc;
    if (op == OP_ADD || op == OP_SUB || op == OP_MUL) {
      in.kind = uvfloat ? (op == OP_ADD ? LUAR_IR_FADD :
                           op == OP_SUB ? LUAR_IR_FSUB : LUAR_IR_FMUL)
                        : (op == OP_ADD ? LUAR_IR_ADD :
                           op == OP_SUB ? LUAR_IR_SUB : LUAR_IR_MUL);
      in.c = (uint8_t)(oc == 0 ? a + 1 : a);
    }
    else {
      int kk = (op == OP_ADDI) ? 0 : GETARG_C(ai);
      int64_t kv = (op == OP_ADDI) ? (int64_t)GETARG_sC(ai)
                                   : ivalue(&fp->k[kk]);
      if (uvfloat) {
        if (op == OP_SUBK)
          return 0;   /* no FSUBK op; keep the fallback */
        in.kind = (op == OP_MULK) ? LUAR_IR_FMULK : LUAR_IR_FADDI;
        in.nval = (double)kv;
      }
      else {
        in.kind = (op == OP_ADDI) ? LUAR_IR_ADDI :
                  (op == OP_ADDK) ? LUAR_IR_ADDK :
                  (op == OP_SUBK) ? LUAR_IR_SUBK : LUAR_IR_MULK;
        in.ival = kv;
        in.nval = (double)kv;
      }
    }
    if (!luar_trace_ir_emit(t, &in))
      return 0;
  }
  return 1;
}


/* LUAR: two captured integer upvalues in the exact affine leaf body
** x*k + c.  The first load uses the function slot a; after the multiply
** the argument slot a+1 is dead and holds the second upvalue as scratch.
** If the second load fails, the helper restores the closure into a so the
** interpreter can still perform the original CALL; the argument stays in
** a+1.  The multiply/add are native integer ops, and the body is guarded
** to have an integer argument. */
static int inline_leaf_call_uv2 (LuaR_TraceIR *t, int a, TValue *fn,
                                 int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2, i3;
  int ki, ci, n, kfloat, cfloat, anyfloat;
  TValue *uk, *uc;
  LuaR_IRIns in;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 2 ||
      fp->numparams != 1 || fp->maxstacksize < 3)
    return 0;
  n = fp->sizecode;
  if (n < 6 || n > 9)
    return 0;
  i0 = fp->code[0];
  if (GET_OPCODE(i0) != OP_GETUPVAL || GETARG_A(i0) != 1)
    return 0;
  i1 = fp->code[1];
  if (GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 1 ||
      GETARG_B(i1) != 0 || GETARG_C(i1) != 1)
    return 0;
  ki = GETARG_B(i0);
  if (ki < 0 || ki >= (int)cl->nupvalues || cl->upvals[ki] == NULL ||
      cl->upvals[ki]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p;
  if (!ttisinteger(uk) && !ttisfloat(uk))
    return 0;
  kfloat = ttisfloat(uk);
  {
    int q = 2;
    while (q < n && (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
                     GET_OPCODE(fp->code[q]) == OP_MMBINI ||
                     GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q + 2 >= n)
      return 0;
    i2 = fp->code[q];
    i3 = fp->code[q + 1];
    if (GET_OPCODE(i2) != OP_GETUPVAL || GETARG_A(i2) != 2)
      return 0;
    if ((GET_OPCODE(i3) != OP_ADD && GET_OPCODE(i3) != OP_SUB &&
         GET_OPCODE(i3) != OP_MUL) ||
        GETARG_A(i3) != 1 || GETARG_B(i3) != 1 || GETARG_C(i3) != 2)
      return 0;
    ci = GETARG_B(i2);
    if (ci < 0 || ci >= (int)cl->nupvalues || cl->upvals[ci] == NULL ||
        cl->upvals[ci]->v.p == NULL)
      return 0;
    uc = cl->upvals[ci]->v.p;
    if (!ttisinteger(uc) && !ttisfloat(uc))
      return 0;
    cfloat = ttisfloat(uc);
    anyfloat = kfloat || cfloat;
    q += 2;
    while (q < n && (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
                     GET_OPCODE(fp->code[q]) == OP_MMBINI ||
                     GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q >= n || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
        GETARG_A(fp->code[q]) != 1)
      return 0;
  }
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI; in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl;
  in.nval = (double)ki;
  in.pc = pc;
  if (!luar_trace_ir_emit(t, &in))
    return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)a; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in))
    return 0;
  memset(&in, 0, sizeof(in));
  in.kind = cfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI;
  in.a = (uint8_t)(a + 1); in.b = 1; in.c = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl;
  in.nval = (double)ci;
  in.pc = pc;
  if (!luar_trace_ir_emit(t, &in))
    return 0;
  memset(&in, 0, sizeof(in));
  {
    int op = GET_OPCODE(i3);
    if (anyfloat)
      in.kind = (op == OP_ADD) ? LUAR_IR_FADD :
                (op == OP_SUB) ? LUAR_IR_FSUB : LUAR_IR_FMUL;
    else
      in.kind = (op == OP_ADD) ? LUAR_IR_ADD :
                (op == OP_SUB) ? LUAR_IR_SUB : LUAR_IR_MUL;
  }
  in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)(a + 1); in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: two parameters and two captured upvalues:
** function (x, y) return x*k + y*c end (also -, *).  x*k runs in the
** function/result slot; c is loaded into the dead x slot, y*c runs there,
** and the final op combines the two temps.  A failed c load restores the
** closure into the result slot; x and y are still intact for the
** interpreter's original CALL. */
static int inline_leaf_call_uv2arg2uv (LuaR_TraceIR *t, int a, TValue *fn,
                                       int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2, i3, i4;
  int ki, ci, kfloat, cfloat, anyfloat;
  TValue *uk, *uc;
  LuaR_IRIns in;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 2 || fp->maxstacksize < 4 || fp->sizecode < 9)
    return 0;
  i0 = fp->code[0];
  i1 = fp->code[1];
  if (GET_OPCODE(i0) != OP_GETUPVAL || GETARG_A(i0) != 2 ||
      GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 2 ||
      GETARG_B(i1) != 0 || GETARG_C(i1) != 2)
    return 0;
  ki = GETARG_B(i0);
  {
    int q = 2;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q + 2 >= fp->sizecode) return 0;
    i2 = fp->code[q];
    i3 = fp->code[q + 1];
    if (GET_OPCODE(i2) != OP_GETUPVAL || GETARG_A(i2) != 3 ||
        GET_OPCODE(i3) != OP_MUL || GETARG_A(i3) != 3 ||
        GETARG_B(i3) != 1 || GETARG_C(i3) != 3)
      return 0;
    ci = GETARG_B(i2);
    q += 2;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q >= fp->sizecode) return 0;
    i4 = fp->code[q];
    if ((GET_OPCODE(i4) != OP_ADD && GET_OPCODE(i4) != OP_SUB &&
         GET_OPCODE(i4) != OP_MUL) ||
        GETARG_A(i4) != 2 || GETARG_B(i4) != 2 || GETARG_C(i4) != 3)
      return 0;
    q++;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
        GETARG_A(fp->code[q]) != 2)
      return 0;
  }
  if (ki < 0 || ki >= (int)cl->nupvalues ||
      ci < 0 || ci >= (int)cl->nupvalues ||
      cl->upvals[ki] == NULL || cl->upvals[ci] == NULL ||
      cl->upvals[ki]->v.p == NULL || cl->upvals[ci]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p;
  uc = cl->upvals[ci]->v.p;
  if ((!ttisinteger(uk) && !ttisfloat(uk)) ||
      (!ttisinteger(uc) && !ttisfloat(uc)))
    return 0;
  kfloat = ttisfloat(uk);
  cfloat = ttisfloat(uc);
  anyfloat = kfloat || cfloat;
  /* Integer shared upvalue, product form: x*k*(y*k) == (k*k)*(x*y).
  ** Square k in the result slot, compute x*y in the dead x slot, then
  ** multiply; one ULOAD is enough. */
  if (ki == ci && !kfloat && GET_OPCODE(i4) == OP_MUL) {
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_ULOADI; in.a = (uint8_t)a;
    in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
    in.b = (uint8_t)a; in.c = (uint8_t)a; in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_MUL; in.a = (uint8_t)(a + 1);
    in.b = (uint8_t)(a + 1); in.c = (uint8_t)(a + 2); in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
    in.b = (uint8_t)a; in.c = (uint8_t)(a + 1); in.pc = pc;
    return luar_trace_ir_emit(t, &in);
  }
  /* Integer shared upvalue: x*k + y*k == (x+y)*k and x*k - y*k ==
  ** (x-y)*k modulo 2^64.  Compute the sum/difference first, then load k
  ** into the dead x slot and multiply once, saving the duplicate ULOAD. */
  if (ki == ci && !kfloat && GET_OPCODE(i4) != OP_MUL) {
    memset(&in, 0, sizeof(in));
    in.kind = (GET_OPCODE(i4) == OP_ADD) ? LUAR_IR_ADD : LUAR_IR_SUB;
    in.a = (uint8_t)a; in.b = (uint8_t)(a + 1);
    in.c = (uint8_t)(a + 2); in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_ULOADI; in.a = (uint8_t)(a + 1);
    in.b = 1; in.c = (uint8_t)a;
    in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
    in.b = (uint8_t)a; in.c = (uint8_t)(a + 1); in.pc = pc;
    return luar_trace_ir_emit(t, &in);
  }
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI; in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)a; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = cfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI;
  in.a = (uint8_t)(a + 1); in.b = 1; in.c = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ci; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = cfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)(a + 1);
  in.b = (uint8_t)(a + 2); in.c = (uint8_t)(a + 1); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  {
    int op = GET_OPCODE(i4);
    if (anyfloat)
      in.kind = (op == OP_ADD) ? LUAR_IR_FADD :
                (op == OP_SUB) ? LUAR_IR_FSUB : LUAR_IR_FMUL;
    else
      in.kind = (op == OP_ADD) ? LUAR_IR_ADD :
                (op == OP_SUB) ? LUAR_IR_SUB : LUAR_IR_MUL;
  }
  in.a = (uint8_t)a; in.b = (uint8_t)a; in.c = (uint8_t)(a + 1);
  in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: two-parameter product chain x*k*y with one captured numeric
** upvalue.  k is loaded into the result slot, multiplied by x and then by
** y; no extra scratch is needed and a failed load leaves the closure. */
static int inline_leaf_call_uv2argprod (LuaR_TraceIR *t, int a, TValue *fn,
                                        int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2;
  int ki, kfloat;
  TValue *uk;
  LuaR_IRIns in;
  if (!ttisLclosure(fn)) return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 2 || fp->maxstacksize < 3 || fp->sizecode < 5)
    return 0;
  i0 = fp->code[0]; i1 = fp->code[1];
  if (GET_OPCODE(i0) != OP_GETUPVAL || GETARG_A(i0) != 2 ||
      GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 2 ||
      GETARG_B(i1) != 0 || GETARG_C(i1) != 2)
    return 0;
  {
    int q = 2;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode) return 0;
    i2 = fp->code[q];
    if (GET_OPCODE(i2) != OP_MUL || GETARG_A(i2) != 2 ||
        GETARG_B(i2) != 2 || GETARG_C(i2) != 1)
      return 0;
    q++;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
        GETARG_A(fp->code[q]) != 2)
      return 0;
  }
  ki = GETARG_B(i0);
  if (ki < 0 || ki >= (int)cl->nupvalues || cl->upvals[ki] == NULL ||
      cl->upvals[ki]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p;
  if (!ttisinteger(uk) && !ttisfloat(uk)) return 0;
  kfloat = ttisfloat(uk);
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI; in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)a; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)(a + 2); in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: two-parameter product chain x*k*y*k with one shared integer
** upvalue, folded to (k*k)*(x*y).  Float is left on the fallback. */
static int inline_leaf_call_uv2argprod2 (LuaR_TraceIR *t, int a, TValue *fn,
                                         int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2, i3, i4;
  int ki, ki2, q;
  TValue *uk;
  LuaR_IRIns in;
  if (!ttisLclosure(fn)) return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 2 || fp->maxstacksize < 3 || fp->sizecode < 7)
    return 0;
  i0 = fp->code[0]; i1 = fp->code[1];
  if (GET_OPCODE(i0) != OP_GETUPVAL || GETARG_A(i0) != 2 ||
      GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 2 ||
      GETARG_B(i1) != 0 || GETARG_C(i1) != 2)
    return 0;
  ki = GETARG_B(i0);
  q = 2;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode) return 0;
  i2 = fp->code[q];
  if (GET_OPCODE(i2) != OP_MUL || GETARG_A(i2) != 2 ||
      GETARG_B(i2) != 2 || GETARG_C(i2) != 1)
    return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode) return 0;
  i3 = fp->code[q];
  if (GET_OPCODE(i3) != OP_GETUPVAL || GETARG_A(i3) != 3)
    return 0;
  ki2 = GETARG_B(i3);
  if (ki2 != ki) return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode) return 0;
  i4 = fp->code[q];
  if (GET_OPCODE(i4) != OP_MUL || GETARG_A(i4) != 2 ||
      GETARG_B(i4) != 2 || GETARG_C(i4) != 3)
    return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
      GETARG_A(fp->code[q]) != 2)
    return 0;
  if (ki < 0 || ki >= (int)cl->nupvalues || cl->upvals[ki] == NULL ||
      cl->upvals[ki]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p;
  if (!ttisinteger(uk)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = LUAR_IR_ULOADI; in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)a; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = LUAR_IR_MUL; in.a = (uint8_t)(a + 1);
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)(a + 2); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)(a + 1); in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: two-parameter leaf body combining one parameter with a captured
** numeric upvalue and adding the other parameter, e.g.
** function (x, y) return x*k + y end or x + y*k.  The multiply runs in
** the function/result slot; the other parameter is the final operand, so
** no extra scratch slot is needed and a failed upvalue load leaves the
** closure in place for the interpreter. */
static int inline_leaf_call_uv2arg (LuaR_TraceIR *t, int a, TValue *fn,
                                    int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2;
  int ki, p, other;
  TValue *uk;
  int kfloat;
  LuaR_IRIns in;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 2 || fp->maxstacksize < 3 || fp->sizecode < 6)
    return 0;
  i0 = fp->code[0];
  if (GET_OPCODE(i0) != OP_GETUPVAL || GETARG_A(i0) != 2)
    return 0;
  ki = GETARG_B(i0);
  if (ki < 0 || ki >= (int)cl->nupvalues || cl->upvals[ki] == NULL ||
      cl->upvals[ki]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p;
  if (!ttisinteger(uk) && !ttisfloat(uk))
    return 0;
  kfloat = ttisfloat(uk);
  i1 = fp->code[1];
  if (GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 2 ||
      GETARG_C(i1) != 2 || (GETARG_B(i1) != 0 && GETARG_B(i1) != 1))
    return 0;
  p = GETARG_B(i1);
  other = 1 - p;
  {
    int q = 2;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q >= fp->sizecode)
      return 0;
    i2 = fp->code[q];
    if (GET_OPCODE(i2) != OP_ADD || GETARG_A(i2) != 2 ||
        !((GETARG_B(i2) == 2 && GETARG_C(i2) == other) ||
          (GETARG_B(i2) == other && GETARG_C(i2) == 2)))
      return 0;
    q++;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
        GETARG_A(fp->code[q]) != 2)
      return 0;
  }
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI; in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1 + p); in.c = (uint8_t)a; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FADD : LUAR_IR_ADD; in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)(a + 1 + other); in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: the reversed affine shape c OP (x*k), where the closure loads c
** first, then k, multiplies the parameter into the second temp and
** applies the op to c and that temp.  The emitted sequence still loads k
** into the function slot, multiplies the argument there, then loads c
** into the dead argument slot; the final op uses c as the left operand
** so subtraction keeps c - x*k.  The same restore and mutation rules as
** the forward affine inliner apply. */
static int inline_leaf_call_uv2rev (LuaR_TraceIR *t, int a, TValue *fn,
                                    int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2, i3;
  int ki, ci, n, kfloat, cfloat, anyfloat;
  TValue *uk, *uc;
  LuaR_IRIns in;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 2 ||
      fp->numparams != 1 || fp->maxstacksize < 3)
    return 0;
  n = fp->sizecode;
  if (n < 6 || n > 9)
    return 0;
  i0 = fp->code[0];
  if (GET_OPCODE(i0) != OP_GETUPVAL || GETARG_A(i0) != 1)
    return 0;
  i1 = fp->code[1];
  if (GET_OPCODE(i1) != OP_GETUPVAL || GETARG_A(i1) != 2)
    return 0;
  i2 = fp->code[2];
  if (GET_OPCODE(i2) != OP_MUL || GETARG_A(i2) != 2 ||
      !((GETARG_B(i2) == 0 && GETARG_C(i2) == 2) ||
        (GETARG_B(i2) == 2 && GETARG_C(i2) == 0)))
    return 0;
  ci = GETARG_B(i0);
  ki = GETARG_B(i1);
  if (ci < 0 || ci >= (int)cl->nupvalues ||
      ki < 0 || ki >= (int)cl->nupvalues ||
      cl->upvals[ci] == NULL || cl->upvals[ki] == NULL ||
      cl->upvals[ci]->v.p == NULL || cl->upvals[ki]->v.p == NULL)
    return 0;
  uc = cl->upvals[ci]->v.p;
  uk = cl->upvals[ki]->v.p;
  if ((!ttisinteger(uc) && !ttisfloat(uc)) ||
      (!ttisinteger(uk) && !ttisfloat(uk)))
    return 0;
  cfloat = ttisfloat(uc);
  kfloat = ttisfloat(uk);
  anyfloat = cfloat || kfloat;
  {
    int q = 3;
    while (q < n && (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
                     GET_OPCODE(fp->code[q]) == OP_MMBINI ||
                     GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q >= n)
      return 0;
    i3 = fp->code[q];
    if ((GET_OPCODE(i3) != OP_ADD && GET_OPCODE(i3) != OP_SUB &&
         GET_OPCODE(i3) != OP_MUL) ||
        GETARG_A(i3) != 1 || GETARG_B(i3) != 1 || GETARG_C(i3) != 2)
      return 0;
    q++;
    while (q < n && (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
                     GET_OPCODE(fp->code[q]) == OP_MMBINI ||
                     GET_OPCODE(fp->code[q]) == OP_MMBINK))
      q++;
    if (q >= n || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
        GETARG_A(fp->code[q]) != 1)
      return 0;
  }
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI; in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)a; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = cfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI;
  in.a = (uint8_t)(a + 1); in.b = 1; in.c = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ci; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  {
    int op = GET_OPCODE(i3);
    if (anyfloat)
      in.kind = (op == OP_ADD) ? LUAR_IR_FADD :
                (op == OP_SUB) ? LUAR_IR_FSUB : LUAR_IR_FMUL;
    else
      in.kind = (op == OP_ADD) ? LUAR_IR_ADD :
                (op == OP_SUB) ? LUAR_IR_SUB : LUAR_IR_MUL;
  }
  in.a = (uint8_t)a; in.b = (uint8_t)(a + 1); in.c = (uint8_t)a;
  in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: three-parameter integer leaf body: two chained arithmetic ops
** over the parameters, no upvalues.  The first op writes the result slot
** from x,y; the second combines that temp with z.  Arguments were already
** guarded as integers by the caller. */
static int inline_leaf_call3 (LuaR_TraceIR *t, int a, TValue *fn, int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1;
  int op0, op1, q;
  LuaR_IRIns in;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues != 0 ||
      fp->numparams != 3 || fp->maxstacksize < 4 || fp->sizecode < 5)
    return 0;
  i0 = fp->code[0];
  op0 = GET_OPCODE(i0);
  if (op0 == OP_MUL && GETARG_A(i0) == 3 &&
      GETARG_B(i0) == 1 && GETARG_C(i0) == 2) {
    /* x + y*z / x - y*z: the product is computed first. */
    int q = 1;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode) return 0;
    i1 = fp->code[q];
    op1 = GET_OPCODE(i1);
    if (op1 != OP_ADD && op1 != OP_SUB) return 0;
    if (GETARG_A(i1) != 3 || GETARG_C(i1) != 3 ||
        !(GETARG_B(i1) == 0 || (op1 == OP_ADD && GETARG_B(i1) == 3)))
      return 0;
    q++;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
        GETARG_A(fp->code[q]) != 3)
      return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
    in.b = (uint8_t)(a + 2); in.c = (uint8_t)(a + 3); in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    if (op1 == OP_SUB) {
      in.kind = LUAR_IR_SUB; in.a = (uint8_t)a;
      in.b = (uint8_t)(a + 1); in.c = (uint8_t)a;
    }
    else {
      in.kind = LUAR_IR_ADD; in.a = (uint8_t)a;
      in.b = (uint8_t)a; in.c = (uint8_t)(a + 1);
    }
    in.pc = pc;
    return luar_trace_ir_emit(t, &in);
  }
  if ((op0 != OP_ADD && op0 != OP_SUB && op0 != OP_MUL) ||
      GETARG_A(i0) != 3 || GETARG_B(i0) != 0 || GETARG_C(i0) != 1)
    return 0;
  q = 1;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK))
    q++;
  if (q >= fp->sizecode)
    return 0;
  i1 = fp->code[q];
  op1 = GET_OPCODE(i1);
  if ((op1 != OP_ADD && op1 != OP_SUB && op1 != OP_MUL) ||
      GETARG_A(i1) != 3 || GETARG_B(i1) != 3 || GETARG_C(i1) != 2)
    return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK))
    q++;
  if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
      GETARG_A(fp->code[q]) != 3)
    return 0;
  memset(&in, 0, sizeof(in));
  in.kind = (op0 == OP_ADD) ? LUAR_IR_ADD :
            (op0 == OP_SUB) ? LUAR_IR_SUB : LUAR_IR_MUL;
  in.a = (uint8_t)a; in.b = (uint8_t)(a + 1); in.c = (uint8_t)(a + 2);
  in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = (op1 == OP_ADD) ? LUAR_IR_ADD :
            (op1 == OP_SUB) ? LUAR_IR_SUB : LUAR_IR_MUL;
  in.a = (uint8_t)a; in.b = (uint8_t)a; in.c = (uint8_t)(a + 3);
  in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: three-parameter leaf with one captured numeric upvalue and two
** additions: x*k+y+z, x+y*k+z, or x+y+z*k.  The first two shapes load k
** into the result slot; the third computes x+y first, then loads k into
** the dead x slot and restores the closure into the result slot if the
** upvalue changed flavour. */
static int inline_leaf_call3uv (LuaR_TraceIR *t, int a, TValue *fn, int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2, i3;
  int ki, kfloat, q, shape, op2, op3;
  TValue *uk;
  LuaR_IRIns in;
  if (!ttisLclosure(fn))
    return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 3 || fp->sizecode < 8)
    return 0;
  i0 = fp->code[0];
  if (GET_OPCODE(i0) == OP_GETUPVAL && GETARG_A(i0) == 3) {
    shape = 0;
    i1 = fp->code[1];
    if (GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 3 ||
        GETARG_C(i1) != 3 || (GETARG_B(i1) != 0 && GETARG_B(i1) != 1))
      return 0;
    ki = GETARG_B(i0);
    {
      int p = GETARG_B(i1), other = 1 - p;
      q = 2;
      while (q < fp->sizecode &&
             (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
              GET_OPCODE(fp->code[q]) == OP_MMBINI ||
              GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
      if (q >= fp->sizecode) return 0;
      i2 = fp->code[q];
      op2 = GET_OPCODE(i2);
      if ((op2 != OP_ADD && op2 != OP_SUB && op2 != OP_MUL) ||
          GETARG_A(i2) != 3)
        return 0;
      if (!((GETARG_B(i2) == 3 && GETARG_C(i2) == other) ||
            (op2 != OP_SUB && GETARG_B(i2) == other &&
             GETARG_C(i2) == 3)))
        return 0;
      q++;
      while (q < fp->sizecode &&
             (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
              GET_OPCODE(fp->code[q]) == OP_MMBINI ||
              GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
      if (q >= fp->sizecode) return 0;
      i3 = fp->code[q];
      op3 = GET_OPCODE(i3);
      if ((op3 != OP_ADD && op3 != OP_SUB && op3 != OP_MUL) ||
          GETARG_A(i3) != 3)
        return 0;
      if (!((GETARG_B(i3) == 3 && GETARG_C(i3) == 2) ||
            (op3 != OP_SUB && GETARG_B(i3) == 2 &&
             GETARG_C(i3) == 3)))
        return 0;
      q++;
      while (q < fp->sizecode &&
             (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
              GET_OPCODE(fp->code[q]) == OP_MMBINI ||
              GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
      if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
          GETARG_A(fp->code[q]) != 3)
        return 0;
      if (ki < 0 || ki >= (int)cl->nupvalues || cl->upvals[ki] == NULL ||
          cl->upvals[ki]->v.p == NULL)
        return 0;
      uk = cl->upvals[ki]->v.p;
      if (!ttisinteger(uk) && !ttisfloat(uk)) return 0;
      kfloat = ttisfloat(uk);
      memset(&in, 0, sizeof(in));
      in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI; in.a = (uint8_t)a;
      in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
      if (!luar_trace_ir_emit(t, &in)) return 0;
      memset(&in, 0, sizeof(in));
      in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
      in.b = (uint8_t)(a + 1 + p); in.c = (uint8_t)a; in.pc = pc;
      if (!luar_trace_ir_emit(t, &in)) return 0;
      memset(&in, 0, sizeof(in));
      if (op2 == OP_ADD)
        in.kind = kfloat ? LUAR_IR_FADD : LUAR_IR_ADD;
      else if (op2 == OP_SUB)
        in.kind = kfloat ? LUAR_IR_FSUB : LUAR_IR_SUB;
      else
        in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL;
      in.a = (uint8_t)a; in.b = (uint8_t)a;
      in.c = (uint8_t)(a + 1 + other); in.pc = pc;
      if (!luar_trace_ir_emit(t, &in)) return 0;
      memset(&in, 0, sizeof(in));
      if (op3 == OP_ADD)
        in.kind = kfloat ? LUAR_IR_FADD : LUAR_IR_ADD;
      else if (op3 == OP_SUB)
        in.kind = kfloat ? LUAR_IR_FSUB : LUAR_IR_SUB;
      else
        in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL;
      in.a = (uint8_t)a; in.b = (uint8_t)a;
      in.c = (uint8_t)(a + 3); in.pc = pc;
      return luar_trace_ir_emit(t, &in);
    }
  }
  op2 = GET_OPCODE(i0);
  if ((op2 != OP_ADD && op2 != OP_SUB && op2 != OP_MUL) ||
      GETARG_A(i0) != 3 || GETARG_B(i0) != 0 || GETARG_C(i0) != 1)
    return 0;
  shape = 1;
  q = 1;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q + 2 >= fp->sizecode) return 0;
  i1 = fp->code[q];
  i2 = fp->code[q + 1];
  if (GET_OPCODE(i1) != OP_GETUPVAL || GETARG_A(i1) != 4 ||
      GET_OPCODE(i2) != OP_MUL || GETARG_A(i2) != 4 ||
      GETARG_B(i2) != 2 || GETARG_C(i2) != 4)
    return 0;
  ki = GETARG_B(i1);
  q += 2;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode) return 0;
  i3 = fp->code[q];
  op3 = GET_OPCODE(i3);
  if ((op3 != OP_ADD && op3 != OP_SUB && op3 != OP_MUL) ||
      GETARG_A(i3) != 3)
    return 0;
  if (!((GETARG_B(i3) == 3 && GETARG_C(i3) == 4) ||
        (op3 != OP_SUB && GETARG_B(i3) == 4 &&
         GETARG_C(i3) == 3)))
    return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
      GETARG_A(fp->code[q]) != 3)
    return 0;
  (void)shape;
  if (ki < 0 || ki >= (int)cl->nupvalues || cl->upvals[ki] == NULL ||
      cl->upvals[ki]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p;
  if (!ttisinteger(uk) && !ttisfloat(uk)) return 0;
  kfloat = ttisfloat(uk);
  memset(&in, 0, sizeof(in));
  in.kind = (op2 == OP_ADD) ? LUAR_IR_ADD :
            (op2 == OP_SUB) ? LUAR_IR_SUB : LUAR_IR_MUL;
  in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)(a + 2); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI;
  in.a = (uint8_t)(a + 1); in.b = 1; in.c = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)(a + 1);
  in.b = (uint8_t)(a + 3); in.c = (uint8_t)(a + 1); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  if (op3 == OP_ADD)
    in.kind = kfloat ? LUAR_IR_FADD : LUAR_IR_ADD;
  else if (op3 == OP_SUB)
    in.kind = kfloat ? LUAR_IR_FSUB : LUAR_IR_SUB;
  else
    in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL;
  in.a = (uint8_t)a; in.b = (uint8_t)a;
  in.c = (uint8_t)(a + 1); in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: three parameters, one upvalue, product-first two-op form
** x*k + y*z / x*k - y*z.  x*k runs in the result slot, y*z in the dead
** x slot, and the final op combines them. */
static int inline_leaf_call3uvprod (LuaR_TraceIR *t, int a, TValue *fn,
                                    int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2, i3;
  int ki, kfloat, q;
  TValue *uk;
  LuaR_IRIns in;
  if (!ttisLclosure(fn)) return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 3 || fp->maxstacksize < 4 || fp->sizecode < 7)
    return 0;
  i0 = fp->code[0]; i1 = fp->code[1];
  if (GET_OPCODE(i0) != OP_GETUPVAL || GETARG_A(i0) != 3 ||
      GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 3 ||
      GETARG_B(i1) != 0 || GETARG_C(i1) != 3)
    return 0;
  ki = GETARG_B(i0);
  q = 2;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode) return 0;
  i2 = fp->code[q];
  if (GET_OPCODE(i2) != OP_MUL || GETARG_A(i2) != 4 ||
      GETARG_B(i2) != 1 || GETARG_C(i2) != 2)
    return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode) return 0;
  i3 = fp->code[q];
  if ((GET_OPCODE(i3) != OP_ADD && GET_OPCODE(i3) != OP_SUB) ||
      GETARG_A(i3) != 3 || GETARG_B(i3) != 3 || GETARG_C(i3) != 4)
    return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
      GETARG_A(fp->code[q]) != 3)
    return 0;
  if (ki < 0 || ki >= (int)cl->nupvalues || cl->upvals[ki] == NULL ||
      cl->upvals[ki]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p;
  if (!ttisinteger(uk) && !ttisfloat(uk)) return 0;
  kfloat = ttisfloat(uk);
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI; in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)a; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = LUAR_IR_MUL; in.a = (uint8_t)(a + 1);
  in.b = (uint8_t)(a + 2); in.c = (uint8_t)(a + 3); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  if (GET_OPCODE(i3) == OP_SUB)
    in.kind = kfloat ? LUAR_IR_FSUB : LUAR_IR_SUB;
  else
    in.kind = kfloat ? LUAR_IR_FADD : LUAR_IR_ADD;
  in.a = (uint8_t)a; in.b = (uint8_t)a; in.c = (uint8_t)(a + 1);
  in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: three parameters, two captured numeric upvalues:
** x*k + y*c + z.  x*k runs in the result slot, y*c in the dead x slot,
** then both are added and z is added.  A failed c load restores the
** closure into the result slot; x/y/z remain intact for the caller. */
static int inline_leaf_call3uv2 (LuaR_TraceIR *t, int a, TValue *fn, int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2, i3, i4, i5;
  int ki, ci, kfloat, cfloat, anyfloat, q, op4, op5;
  TValue *uk, *uc;
  LuaR_IRIns in;
  if (!ttisLclosure(fn)) return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 3 || fp->maxstacksize < 5 || fp->sizecode < 11)
    return 0;
  i0 = fp->code[0]; i1 = fp->code[1];
  if (GET_OPCODE(i0) != OP_GETUPVAL || GETARG_A(i0) != 3 ||
      GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 3 ||
      GETARG_B(i1) != 0 || GETARG_C(i1) != 3)
    return 0;
  ki = GETARG_B(i0);
  q = 2;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q + 2 >= fp->sizecode) return 0;
  i2 = fp->code[q]; i3 = fp->code[q + 1];
  if (GET_OPCODE(i2) != OP_GETUPVAL || GETARG_A(i2) != 4 ||
      GET_OPCODE(i3) != OP_MUL || GETARG_A(i3) != 4 ||
      GETARG_B(i3) != 1 || GETARG_C(i3) != 4)
    return 0;
  ci = GETARG_B(i2);
  q += 2;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode) return 0;
  i4 = fp->code[q];
  op4 = GET_OPCODE(i4);
  if ((op4 != OP_ADD && op4 != OP_SUB) || GETARG_A(i4) != 3)
    return 0;
  if (!((GETARG_B(i4) == 3 && GETARG_C(i4) == 4) ||
        (op4 != OP_SUB && GETARG_B(i4) == 4 && GETARG_C(i4) == 3)))
    return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode) return 0;
  i5 = fp->code[q];
  op5 = GET_OPCODE(i5);
  if ((op5 != OP_ADD && op5 != OP_SUB) || GETARG_A(i5) != 3)
    return 0;
  if (!((GETARG_B(i5) == 3 && GETARG_C(i5) == 2) ||
        (op5 != OP_SUB && GETARG_B(i5) == 2 && GETARG_C(i5) == 3)))
    return 0;
  q++;
  while (q < fp->sizecode &&
         (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
          GET_OPCODE(fp->code[q]) == OP_MMBINI ||
          GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
  if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
      GETARG_A(fp->code[q]) != 3)
    return 0;
  if (ki < 0 || ki >= (int)cl->nupvalues ||
      ci < 0 || ci >= (int)cl->nupvalues ||
      cl->upvals[ki] == NULL || cl->upvals[ci] == NULL ||
      cl->upvals[ki]->v.p == NULL || cl->upvals[ci]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p; uc = cl->upvals[ci]->v.p;
  if ((!ttisinteger(uk) && !ttisfloat(uk)) ||
      (!ttisinteger(uc) && !ttisfloat(uc))) return 0;
  kfloat = ttisfloat(uk); cfloat = ttisfloat(uc);
  anyfloat = kfloat || cfloat;
  /* Shared integer upvalue: x*k +/- y*k +/- z folds to
  ** (x +/- y)*k +/- z with one ULOAD. */
  if (ki == ci && !kfloat) {
    memset(&in, 0, sizeof(in));
    in.kind = (op4 == OP_ADD) ? LUAR_IR_ADD : LUAR_IR_SUB;
    in.a = (uint8_t)a;
    in.b = (uint8_t)(a + 1); in.c = (uint8_t)(a + 2); in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_ULOADI; in.a = (uint8_t)(a + 1);
    in.b = 1; in.c = (uint8_t)a;
    in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
    in.b = (uint8_t)a; in.c = (uint8_t)(a + 1); in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = (op5 == OP_ADD) ? LUAR_IR_ADD : LUAR_IR_SUB;
    in.a = (uint8_t)a;
    in.b = (uint8_t)a; in.c = (uint8_t)(a + 3); in.pc = pc;
    return luar_trace_ir_emit(t, &in);
  }
  if (ki == ci && (op4 != OP_ADD || op5 != OP_ADD))
    return 0;   /* shared float sub stays on the interpreter */
  if (ki != ci && (op4 != OP_ADD || op5 != OP_ADD))
    return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI; in.a = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)a; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = cfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI;
  in.a = (uint8_t)(a + 1); in.b = 1; in.c = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ci; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = cfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)(a + 1);
  in.b = (uint8_t)(a + 2); in.c = (uint8_t)(a + 1); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = anyfloat ? LUAR_IR_FADD : LUAR_IR_ADD; in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)(a + 1); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = anyfloat ? LUAR_IR_FADD : LUAR_IR_ADD; in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)(a + 3); in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* LUAR: three parameters, one upvalue, three-operation product forms:
** x+y*z*k, x-y*z*k and x*y*z*k. */
static int inline_leaf_call3uv3op (LuaR_TraceIR *t, int a, TValue *fn,
                                   int pc) {
  LClosure *cl;
  Proto *fp;
  Instruction i0, i1, i2, i3;
  int ki, kfloat, q, finalop, shape;
  TValue *uk;
  LuaR_IRIns in;
  if (!ttisLclosure(fn)) return 0;
  cl = (LClosure *)fn->value_.gc;
  fp = cl->p;
  if (fp == NULL || isvararg(fp) || cl->nupvalues < 1 ||
      fp->numparams != 3 || fp->maxstacksize < 5 || fp->sizecode < 8)
    return 0;
  i0 = fp->code[0];
  if (GET_OPCODE(i0) == OP_MUL && GETARG_A(i0) == 3 &&
      GETARG_B(i0) == 1 && GETARG_C(i0) == 2) {
    /* x + y*z*k / x - y*z*k */
    shape = 0;
    q = 1;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q + 1 >= fp->sizecode) return 0;
    i1 = fp->code[q]; i2 = fp->code[q + 1];
    if (GET_OPCODE(i1) != OP_GETUPVAL || GETARG_A(i1) != 4 ||
        GET_OPCODE(i2) != OP_MUL || GETARG_A(i2) != 3 ||
        GETARG_B(i2) != 3 || GETARG_C(i2) != 4)
      return 0;
    ki = GETARG_B(i1);
    q += 2;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode) return 0;
    i3 = fp->code[q];
    finalop = GET_OPCODE(i3);
    if ((finalop != OP_ADD && finalop != OP_SUB) ||
        GETARG_A(i3) != 3 || GETARG_B(i3) != 0 || GETARG_C(i3) != 3)
      return 0;
    q++;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
        GETARG_A(fp->code[q]) != 3)
      return 0;
  }
  else if (GET_OPCODE(i0) == OP_MUL && GETARG_A(i0) == 3 &&
           GETARG_B(i0) == 0 && GETARG_C(i0) == 1) {
    /* x*y*z*k */
    shape = 1;
    q = 1;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode) return 0;
    i1 = fp->code[q];
    if (GET_OPCODE(i1) != OP_MUL || GETARG_A(i1) != 3 ||
        GETARG_B(i1) != 3 || GETARG_C(i1) != 2)
      return 0;
    q++;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode) return 0;
    i2 = fp->code[q];
    if (GET_OPCODE(i2) != OP_GETUPVAL || GETARG_A(i2) != 4)
      return 0;
    ki = GETARG_B(i2);
    q++;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode) return 0;
    i3 = fp->code[q];
    if (GET_OPCODE(i3) != OP_MUL || GETARG_A(i3) != 3 ||
        GETARG_B(i3) != 3 || GETARG_C(i3) != 4)
      return 0;
    q++;
    while (q < fp->sizecode &&
           (GET_OPCODE(fp->code[q]) == OP_MMBIN ||
            GET_OPCODE(fp->code[q]) == OP_MMBINI ||
            GET_OPCODE(fp->code[q]) == OP_MMBINK)) q++;
    if (q >= fp->sizecode || GET_OPCODE(fp->code[q]) != OP_RETURN1 ||
        GETARG_A(fp->code[q]) != 3)
      return 0;
  }
  else
    return 0;
  if (ki < 0 || ki >= (int)cl->nupvalues || cl->upvals[ki] == NULL ||
      cl->upvals[ki]->v.p == NULL)
    return 0;
  uk = cl->upvals[ki]->v.p;
  if (!ttisinteger(uk) && !ttisfloat(uk)) return 0;
  kfloat = ttisfloat(uk);
  if (shape == 0) {
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
    in.b = (uint8_t)(a + 2); in.c = (uint8_t)(a + 3); in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = LUAR_IR_ULOADI;   /* placeholder replaced below */
    in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI;
    in.a = (uint8_t)(a + 2); in.b = 2; in.c = (uint8_t)a;
    in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
    in.b = (uint8_t)a; in.c = (uint8_t)(a + 2); in.pc = pc;
    if (!luar_trace_ir_emit(t, &in)) return 0;
    memset(&in, 0, sizeof(in));
    if (finalop == OP_SUB)
      in.kind = kfloat ? LUAR_IR_FSUB : LUAR_IR_SUB;
    else
      in.kind = kfloat ? LUAR_IR_FADD : LUAR_IR_ADD;
    in.a = (uint8_t)a; in.b = (uint8_t)(a + 1); in.c = (uint8_t)a;
    in.pc = pc;
    return luar_trace_ir_emit(t, &in);
  }
  /* x*y*z*k: x*y and *z in the result slot, then k in the dead x slot. */
  memset(&in, 0, sizeof(in));
  in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)(a + 1); in.c = (uint8_t)(a + 2); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)(a + 3); in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_ULOADF : LUAR_IR_ULOADI;
  in.a = (uint8_t)(a + 1); in.b = 1; in.c = (uint8_t)a;
  in.ival = (int64_t)(intptr_t)cl; in.nval = (double)ki; in.pc = pc;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  memset(&in, 0, sizeof(in));
  in.kind = kfloat ? LUAR_IR_FMUL : LUAR_IR_MUL; in.a = (uint8_t)a;
  in.b = (uint8_t)a; in.c = (uint8_t)(a + 1); in.pc = pc;
  return luar_trace_ir_emit(t, &in);
}


/* Record-time proof that a CALL argument slot was just loaded with an
** integer value.  The live slot cannot be inspected: a cdata call goes
** through the __call metamethod, whose trampoline shifts the arguments up
** one slot before the call returns, so after the call base[a+1] holds the
** function cdata instead of the argument.  Instead, check that the
** preceding bytecode instruction (skipping MMBIN fallback markers, which
** the recorder ignores) writes this slot with an integer-producing
** operation. */
static int ir_call_arg_is_int (Proto *p, int pc, int argslot, TValue *base) {
  Instruction prev;
  int q;
  if (pc <= 0 || pc > p->sizecode)
    return 0;
  q = pc - 1;
  while (q > 0 &&
         (GET_OPCODE(p->code[q]) == OP_MMBIN ||
          GET_OPCODE(p->code[q]) == OP_MMBINI ||
          GET_OPCODE(p->code[q]) == OP_MMBINK))
    q--;
  prev = p->code[q];
  if (GETARG_A(prev) != argslot)
    return 0;
  switch (GET_OPCODE(prev)) {
    case OP_LOADI:
    case OP_ADDI:
      return 1;
    case OP_MOVE: {
      int src = GETARG_B(prev);
      return src >= 0 && src < p->maxstacksize && ttisinteger(&base[src]);
    }
    default:
      return 0;
  }
}


/* Record-time proof that a CALL argument slot was just loaded with a
** double value accepted by CCALL1DD: a MOVE from a live float slot or a
** LOADK of a float constant.  MMBIN fallback markers are skipped, like in
** the integer proof above.  Cdata reads and float arithmetic are proved
** from the recorded IR instead (see ir_last_op_writes_float). */
static int ir_find_arg_double (Proto *p, int q, int argslot, TValue *base) {
  Instruction prev;
  if (q < 0 || q >= p->sizecode)
    return -1;
  while (q > 0 &&
         (GET_OPCODE(p->code[q]) == OP_MMBIN ||
          GET_OPCODE(p->code[q]) == OP_MMBINI ||
          GET_OPCODE(p->code[q]) == OP_MMBINK))
    q--;
  prev = p->code[q];
  if (GETARG_A(prev) != argslot)
    return -1;
  switch (GET_OPCODE(prev)) {
    case OP_LOADF:
      return q;
    case OP_LOADK: {
      int k = GETARG_Bx(prev);
      if (k >= 0 && k < p->sizek && ttisfloat(&p->k[k]))
        return q;
      return -1;
    }
    case OP_MOVE: {
      int src = GETARG_B(prev);
      if (src >= 0 && src < p->maxstacksize && ttisfloat(&base[src]))
        return q;
      return -1;
    }
    default:
      return -1;
  }
}


static int ir_find_arg_int (Proto *p, int q, int argslot, TValue *base);

static int ir_call_args_ddi (Proto *p, int q, int argbase, TValue *base) {
  int q3 = ir_find_arg_int(p, q - 1, argbase + 2, base);
  int q2 = q3 >= 0 ? ir_find_arg_double(p, q3 - 1, argbase + 1, base) : -1;
  int q1 = q2 >= 0 ? ir_find_arg_double(p, q2 - 1, argbase, base) : -1;
  return q1 >= 0;
}


static int ir_call_args_if (Proto *p, int q, int argbase, TValue *base) {
  int qf = ir_find_arg_double(p, q - 1, argbase + 1, base);
  int qi = qf >= 0 ? ir_find_arg_int(p, qf - 1, argbase, base) : -1;
  return qf >= 0 && qi >= 0;
}


static int ir_call_args_fi (Proto *p, int q, int argbase, TValue *base) {
  int qi = ir_find_arg_int(p, q - 1, argbase + 1, base);
  int qf = qi >= 0 ? ir_find_arg_double(p, qi - 1, argbase, base) : -1;
  return qi >= 0 && qf >= 0;
}


static int ir_call_args_id (Proto *p, int q, int argbase, TValue *base) {
  int qd = ir_find_arg_double(p, q - 1, argbase + 1, base);
  int qi = qd >= 0 ? ir_find_arg_int(p, qd - 1, argbase, base) : -1;
  return qd >= 0 && qi >= 0;
}


static int ir_find_arg_int (Proto *p, int q, int argslot, TValue *base) {
  Instruction prev;
  if (q < 0 || q >= p->sizecode)
    return -1;
  while (q > 0 &&
         (GET_OPCODE(p->code[q]) == OP_MMBIN ||
          GET_OPCODE(p->code[q]) == OP_MMBINI ||
          GET_OPCODE(p->code[q]) == OP_MMBINK))
    q--;
  prev = p->code[q];
  if (GETARG_A(prev) != argslot)
    return -1;
  switch (GET_OPCODE(prev)) {
    case OP_LOADI:
    case OP_ADDI:
      return q;
    case OP_MOVE: {
      int src = GETARG_B(prev);
      if (src >= 0 && src < p->maxstacksize && ttisinteger(&base[src]))
        return q;
      return -1;
    }
    default:
      return -1;
  }
}


static int ir_call_arg_is_double (Proto *p, int pc, int argslot,
                                  TValue *base) {
  if (pc <= 0 || pc > p->sizecode)
    return 0;
  return ir_find_arg_double(p, pc - 1, argslot, base) >= 0;
}


/* Two-argument form: arg2 is the last argument-producing instruction
** before CALL, arg1 immediately precedes it (MMBIN markers skipped). */
static int ir_call_args2_are_double (Proto *p, int pc, int arg1, int arg2,
                                     TValue *base) {
  int q2, q1;
  if (pc <= 0 || pc > p->sizecode)
    return 0;
  q2 = ir_find_arg_double(p, pc - 1, arg2, base);
  if (q2 < 0)
    return 0;
  q1 = ir_find_arg_double(p, q2 - 1, arg1, base);
  return q1 >= 0;
}


/* True when instruction `kind` writes a stack slot in `a`.  Mutating
** instructions (stores, table writes, guards and control flow) keep their
** operand in `a`, so a backward scan for the producer of a value slot must
** step over them instead of treating them as writes. */
static int ir_writes_slot (uint8_t kind) {
  switch (kind) {
    case LUAR_IR_SLOAD:
    case LUAR_IR_ULOAD:
    case LUAR_IR_SSTORE:
    case LUAR_IR_LOADI:
    case LUAR_IR_LOADF:
    case LUAR_IR_KSTR:
    case LUAR_IR_KBOOL:
    case LUAR_IR_ADDI:
    case LUAR_IR_ADDK:
    case LUAR_IR_SUBK:
    case LUAR_IR_MULK:
    case LUAR_IR_DIVK:
    case LUAR_IR_MODK:
    case LUAR_IR_IDIVK:
    case LUAR_IR_ADD:
    case LUAR_IR_SUB:
    case LUAR_IR_MUL:
    case LUAR_IR_DIV:
    case LUAR_IR_TGET:
    case LUAR_IR_TGETI:
    case LUAR_IR_TGETK:
    case LUAR_IR_TGETKF:
    case LUAR_IR_TGETKS:
    case LUAR_IR_TGETKB:
    case LUAR_IR_TGETKT:
    case LUAR_IR_TNEW:
    case LUAR_IR_CONCAT2:
    case LUAR_IR_CONCAT3:
    case LUAR_IR_CONCATN:
    case LUAR_IR_STRLEN:
    case LUAR_IR_TLEN:
    case LUAR_IR_CGETI:
    case LUAR_IR_CGETF:
    case LUAR_IR_CGETFIELD:
    case LUAR_IR_CPGETI:
    case LUAR_IR_CPGETI64:
    case LUAR_IR_CPGETF:
    case LUAR_IR_CCALL0I:
    case LUAR_IR_CCALL0D:
    case LUAR_IR_CCALL1I:
    case LUAR_IR_CCALL1DI:
    case LUAR_IR_CCALL1DD:
    case LUAR_IR_CCALL1FF:
    case LUAR_IR_CCALL2II:
    case LUAR_IR_CCALL2DD:
    case LUAR_IR_CCALL2FF:
    case LUAR_IR_CCALL2DI:
    case LUAR_IR_CCALL2ID:
    case LUAR_IR_CCALL2FI:
    case LUAR_IR_CCALL2IF:
    case LUAR_IR_CCALL2FD:
    case LUAR_IR_CCALL2DF:
    case LUAR_IR_CCALL3DD:
    case LUAR_IR_CCALL3DDI:
    case LUAR_IR_CCALL3DID:
    case LUAR_IR_CCALL3IDD:
    case LUAR_IR_TGETF:
    case LUAR_IR_ITOF:
    case LUAR_IR_FADDI:
    case LUAR_IR_FMULK:
    case LUAR_IR_FADD:
    case LUAR_IR_FSUB:
    case LUAR_IR_FDIVK:
      return 1;
    default:
      return 0;
  }
}


/* True when the latest IR writer of `slot` before the current end is an op
** of `kind`.  Used to ensure a recorded ULOAD value is still the current
** function-slot value at CALL time. */
static int ir_latest_writer_is (const LuaR_TraceIR *t, int slot,
                                uint8_t kind) {
  int i;
  for (i = t->nins - 1; i >= 0; i--) {
    if (t->ins[i].a != slot || !ir_writes_slot(t->ins[i].kind))
      continue;
    return t->ins[i].kind == kind;
  }
  return 0;
}


static int ir_slot_const_int (const LuaR_TraceIR *t, int slot,
                             TValue *known, int64_t *out) {
  int i;
  (void)known;
  for (i = t->nins - 1; i >= 0; i--) {
    if (t->ins[i].a != slot || !ir_writes_slot(t->ins[i].kind))
      continue;
    if (t->ins[i].kind == LUAR_IR_LOADI) {
      *out = t->ins[i].ival;
      return 1;
    }
    /* A ULOAD is a live upvalue, not a compile-time constant: folding its
    ** record-time value would freeze later integer changes. */
    return 0;
  }
  return 0;
}




static int ir_slot_is_int (const LuaR_TraceIR *t, int slot, int end,
                           int depth) {
  int i;
  if (depth > 8)
    return 0;
  for (i = end - 1; i >= 0; i--) {
    if (t->ins[i].kind == LUAR_IR_GUARD && t->ins[i].a == slot)
      return t->ins[i].b == LUAR_IR_TAG_INT;
    if (t->ins[i].a != slot || !ir_writes_slot(t->ins[i].kind))
      continue;
    if (t->ins[i].kind == LUAR_IR_LOADI ||
        t->ins[i].kind == LUAR_IR_ADDI)
      return 1;
    if (t->ins[i].kind == LUAR_IR_MULK && t->ins[i].kfloat)
      return 0;
    if (t->ins[i].kind == LUAR_IR_MULK ||
        t->ins[i].kind == LUAR_IR_ADDK ||
        t->ins[i].kind == LUAR_IR_SUBK)
      return ir_slot_is_int(t, t->ins[i].b, i, depth + 1);
    if (t->ins[i].kind == LUAR_IR_SLOAD)
      return ir_slot_is_int(t, t->ins[i].b, i, depth + 1);
    return 0;
  }
  return 0;
}


static int ir_ins_is_float (const LuaR_TraceIR *t, int i, int depth);


/* Does the latest writer of `slot` before instruction `end` carry a float
** tag at runtime?  Only ops whose result is provably a Lua float qualify:
** `/` is always float, `*` is float with a float constant or a float
** operand, and `+`/`-` are float when either operand is float.  Unknown
** producers return false so the call stays on the interpreter path. */
static int ir_slot_is_float (const LuaR_TraceIR *t, int slot, int end,
                             int depth) {
  int i;
  if (depth > 8)
    return 0;
  for (i = end - 1; i >= 0; i--) {
    if (t->ins[i].kind == LUAR_IR_GUARD && t->ins[i].a == slot)
      return t->ins[i].b == LUAR_IR_TAG_FLOAT;
    if (t->ins[i].a != slot || !ir_writes_slot(t->ins[i].kind))
      continue;
    return ir_ins_is_float(t, i, depth);
  }
  return 0;
}


static int ir_ins_is_float (const LuaR_TraceIR *t, int i, int depth) {
  const LuaR_IRIns *in = &t->ins[i];
  switch (in->kind) {
    case LUAR_IR_LOADF:
    case LUAR_IR_CGETF:
    case LUAR_IR_CPGETF:
    case LUAR_IR_CCALL1DI:
    case LUAR_IR_CCALL1DD:
    case LUAR_IR_CCALL1FF:
    case LUAR_IR_CCALL2DD:
    case LUAR_IR_CCALL3DD:
    case LUAR_IR_TGETF:
    case LUAR_IR_ITOF:
    case LUAR_IR_FADDI:
    case LUAR_IR_FMULK:
    case LUAR_IR_FADD:
    case LUAR_IR_FSUB:
    case LUAR_IR_FDIVK:
      return 1;
    case LUAR_IR_CGETFIELD:
      return in->c == 2;
    case LUAR_IR_DIVK:
      return 1;   /* Lua `/` always produces a float */
    case LUAR_IR_MULK:
      return in->kfloat || ir_slot_is_float(t, in->b, i, depth + 1);
    case LUAR_IR_ADD:
    case LUAR_IR_SUB:
      return ir_slot_is_float(t, in->b, i, depth + 1) ||
             ir_slot_is_float(t, in->c, i, depth + 1);
    case LUAR_IR_SLOAD:
      return ir_slot_is_float(t, in->b, i, depth + 1);
    default:
      return 0;
  }
}


/* The last recorded IR op must produce the float that the CALL argument
** slot holds.  This covers direct cdata reads (CGETF/CPGETF/
** CGETFIELD-float) and float arithmetic on them (MULK, DIVK, ADD, SUB);
** ir_floatify later turns the arithmetic into the corresponding float op.
** The guard emitted before CCALL1DD still validates the runtime tag. */
static int ir_last_op_writes_float (const LuaR_TraceIR *t, int slot) {
  int last;
  if (t == NULL || t->nins <= 0)
    return 0;
  last = t->nins - 1;
  if (t->ins[last].a != slot || !ir_writes_slot(t->ins[last].kind))
    return 0;
  return ir_ins_is_float(t, last, 0);
}


/* Three-argument form: arg3 is the last producer before CALL, then arg2,
** then arg1, each MOVE from a live float slot or LOADK float. */
static int ir_call_args3_are_double (Proto *p, int pc, int arg1, int arg2,
                                     int arg3, TValue *base) {
  int q3, q2, q1;
  if (pc <= 0 || pc > p->sizecode)
    return 0;
  q3 = ir_find_arg_double(p, pc - 1, arg3, base);
  if (q3 < 0)
    return 0;
  q2 = ir_find_arg_double(p, q3 - 1, arg2, base);
  if (q2 < 0)
    return 0;
  q1 = ir_find_arg_double(p, q2 - 1, arg1, base);
  return q1 >= 0;
}


static LClosure *ir_current_closure (lua_State *L) {
  CallInfo *ci;
  if (L == NULL || (ci = L->ci) == NULL)
    return NULL;
  if (!ttisLclosure(s2v(ci->func.p)))
    return NULL;
  return clLvalue(s2v(ci->func.p));
}


static int record_loop (Proto *p, int start, int backedge, TValue *base,
                        lua_State *L, LuaR_TraceIR *t, int partial,
                        int *callpc, int suffix) {
  int pc, ns = p->maxstacksize;
  int seen[LUAR_IR_MAX_SLOTS];
  int pend_i64_src = -1, pend_i64_key = -1, pend_i64_dst = -1;
  int pend_i64_pc = -1, pend_i64_addpc = -1;
  int64_t pend_i64_delta = 0;
  int pend_i64_op = 0;
  int fn_src[LUAR_IR_MAX_SLOTS];
  int known[LUAR_IR_MAX_SLOTS];
  TValue known_fn[LUAR_IR_MAX_SLOTS];
  TValue known_cval[LUAR_IR_MAX_SLOTS];
  LuaR_IRIns in;
  LuaR_IRExitState ex;
  int sawloop = 0, partial_done = 0;
  int tfor_a = -1, tfor_nres = 0, tfor_mode = 0, tfor_kind = 0;
  int tfor_width = 0, tfor_uns = 0, tfor_cstep = 0;
  if (callpc != NULL) *callpc = -1;
  if (ns > LUAR_IR_MAX_SLOTS) ns = LUAR_IR_MAX_SLOTS;
  luar_trace_ir_init(t, p, start, ns, 0);
  memset(seen, 0, sizeof(seen));
  memset(fn_src, -1, sizeof(fn_src));
  memset(known, 0, sizeof(known));
  memset(known_fn, 0, sizeof(known_fn));
  memset(known_cval, 0, sizeof(known_cval));
  memset(&in, 0, sizeof(in));
  /* LUAR: a generic-for loop over a bulk FFI iterator is a valid J4 root.
  ** The body runs between the TFORLOOP target and the TFORCALL right
  ** before the backedge, so the trace re-runs the interpreter's bulk fast
  ** path at the end of every iteration.  Only the exact body start is
  ** accepted: a side or suffix segment starting at TFORCALL has no valid
  ** TFORLOOP entry state. */
  if (GET_OPCODE(p->code[backedge]) == OP_TFORLOOP) {
    Instruction tc = (backedge > start) ? p->code[backedge - 1] : 0;
    int tag = 0;
    if (partial || suffix || backedge <= start)
      return 0;
    if (GET_OPCODE(tc) != OP_TFORCALL ||
        GETARG_A(tc) != GETARG_A(p->code[backedge]) ||
        start != backedge + 1 - (int)GETARG_Bx(p->code[backedge]))
      return 0;
    tfor_a = GETARG_A(tc);
    tfor_nres = GETARG_C(tc);
    if (tfor_a + 2 + tfor_nres >= ns)
      return 0;
    if (luar_trace_bulk_tfor_ok(&base[tfor_a], tfor_nres, &tag,
                                &tfor_mode, &tfor_kind, &tfor_width,
                                &tfor_uns)) {
      /* The body's guards are taken from the live slot holding the
      ** current element; it must already carry the iterator's stable tag.
      ** The iterator closure itself is not guarded: a generic-for rebuilds
      ** it on every call, and the bulk helper re-validates it on each
      ** native step, so the trace stays usable across closures of the same
      ** kind. */
      if (ir_tag(&base[tfor_a + (tfor_nres >= 2 ? 4 : 3)]) != tag)
        return 0;
    }
    else if (tfor_a + 5 < ns &&
             (ttisCclosure(&base[tfor_a]) || ttislcf(&base[tfor_a]) ||
              ttisLclosure(&base[tfor_a]))) {
      /* LUAR: a generic-for over any function-valued iterator is also a
      ** valid J4 root.  A TFORCSTEP helper performs the exact TFORCALL
      ** (slot copies, luaD_call, result slots) plus the TFORLOOP control
      ** test at the end of each native iteration, so the loop stays native
      ** without modelling the call.  For a Lua-closure iterator the helper
      ** runs the callee through the same luaD_call the interpreter uses,
      ** so yield/error/stack semantics are identical by construction; the
      ** callee's own loops keep their JIT hooks.  The helper re-reads and
      ** re-validates the iterator slot on every step (a non-function value
      ** falls back to the interpreter at the TFORCALL pc); the body's own
      ** guards validate the result slots on every iteration, so no
      ** iterator or result guard is recorded here.  The call frame needs
      ** slots a+3..a+5, hence the stronger bound. */
      tfor_cstep = 1;
    }
    else
      return 0;
  }
  for (pc = start; pc <= backedge; pc++) {
    Instruction ins = p->code[pc];
    int a = GETARG_A(ins), b = GETARG_B(ins), c = GETARG_C(ins);
    /* LUAR: explicitly zero this per-instruction emit result.  The field
    ** chain reader below consults it when a chain was extended but did not
    ** end in a usable SETFIELD; leaving it uninitialized made that decision
    ** depend on stale stack contents. */
    int r = 0;
    /* Every opcode sets only the fields it uses.  Clear the instruction
    ** first so no value from a previous opcode (for example FORLOOP's
    ** kfloat control-flavour flag) leaks into EXIT/RET or another kind. */
    memset(&in, 0, sizeof(in));
    if (suffix && pc == backedge) {
      in.kind = LUAR_IR_RET; in.pc = pc;
      return luar_trace_ir_emit(t, &in);
    }
    if (a >= ns || (b >= ns && GET_OPCODE(ins) != OP_MMBINK &&
                    GET_OPCODE(ins) != OP_MMBINI &&
                    GET_OPCODE(ins) != OP_LOADK &&
                    GET_OPCODE(ins) != OP_LOADI &&
                    GET_OPCODE(ins) != OP_LOADF &&
                    GET_OPCODE(ins) != OP_FORLOOP &&
                    GET_OPCODE(ins) != OP_NEWTABLE &&
                    GET_OPCODE(ins) != OP_SETLIST) ||
        (c >= ns && (GET_OPCODE(ins) == OP_ADD ||
                     GET_OPCODE(ins) == OP_SUB ||
                     GET_OPCODE(ins) == OP_MUL ||
                     GET_OPCODE(ins) == OP_DIV))) {
      return 0;
    }
    switch (GET_OPCODE(ins)) {
      case OP_GETUPVAL: {
        LClosure *cl = ir_current_closure(L);
        TValue uv;
        int idx = b;
        if (cl == NULL || idx < 0 || idx >= (int)cl->nupvalues ||
            cl->upvals[idx] == NULL || cl->upvals[idx]->v.p == NULL)
          return 0;
        uv = *cl->upvals[idx]->v.p;
        in.kind = LUAR_IR_ULOAD; in.a = (uint8_t)a;
        in.ival = (int64_t)(intptr_t)cl;
        in.nval = (double)idx;
        in.pc = pc;
        r = luar_trace_ir_emit(t, &in);
        if (!r) return 0;
        if (luar_ffi_trace_is_function(&uv)) {
          known_fn[a] = uv;
          known[a] = 1;
        }
        else if (ttisLclosure(&uv)) {
          /* A Lua closure upvalue gets no tag guard: its only traceable
          ** use is as a CALL target, where the CGUARD validates the
          ** closure identity.  A tag guard here would be TAG_OTHER and
          ** poison the integer-only check; any non-call use of the slot
          ** re-guards against it and rejects the trace as before.  The
          ** closure itself is remembered in known_fn: at the backedge the
          ** destination slot already holds the previous call's result,
          ** not the closure, so the live stack cannot provide it. */
          known_fn[a] = uv;
          known[a] = 1;
          fn_src[a] = a;
          seen[a] = 0;
        }
        else if (ttisboolean(&uv)) {
          /* Dynamic-key writes validate the value tag at runtime; no
          ** boolean guard tag is needed for this ULOAD. */
          known_cval[a] = uv;
          seen[a] = 1;
        }
        else {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
          in.b = (uint8_t)ir_tag(&uv); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          if (r)
            known_cval[a] = uv;
        }
        break;
      }
      case OP_MOVE:
        if (ttisLclosure(&base[b])) {
          fn_src[a] = b;
          in.kind = LUAR_IR_SLOAD; in.a = (uint8_t)a; in.b = (uint8_t)b;
          in.pc = pc;
          seen[a] = 0;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (partial && b < ns && ir_tag(&base[b]) == LUAR_IR_TAG_OTHER) {
          in.kind = LUAR_IR_SLOAD; in.a = (uint8_t)a; in.b = (uint8_t)b;
          in.pc = pc;
          seen[a] = 0;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (luar_ffi_trace_ccall0_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall1_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall1di_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall1dd_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall1ff_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall2dd_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall2ff_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall2di_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall2ii_kind(&base[b]) > 0 ||
            luar_ffi_trace_ccall3dd_kind(&base[b]) > 0) {
          in.kind = LUAR_IR_SLOAD; in.a = (uint8_t)a; in.b = (uint8_t)b;
          in.pc = pc;
          fn_src[a] = b;
          seen[a] = 0;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!seen[b] && b < ns && !ttisstring(&base[b])) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
          in.b = (uint8_t)ir_tag(&base[b]); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[b] = 1;
        }
        in.kind = LUAR_IR_SLOAD; in.a = (uint8_t)a; in.b = (uint8_t)b;
        in.pc = pc;
        seen[a] = 0;
        r = luar_trace_ir_emit(t, &in);
        break;
      case OP_LOADI:
        in.kind = LUAR_IR_LOADI; in.a = (uint8_t)a;
        in.ival = GETARG_sBx(ins); in.pc = pc;
        r = luar_trace_ir_emit(t, &in);
        break;
      case OP_LOADF:
        in.kind = LUAR_IR_LOADF; in.a = (uint8_t)a;
        in.nval = (double)GETARG_sBx(ins); in.pc = pc;
        r = luar_trace_ir_emit(t, &in);
        break;
      case OP_LOADTRUE:
      case OP_LOADFALSE: {
        in.kind = LUAR_IR_KBOOL; in.a = (uint8_t)a;
        in.nval = GET_OPCODE(ins) == OP_LOADTRUE ? 1.0 : 0.0;
        in.pc = pc;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_LOADK: {
        int k = GETARG_Bx(ins);
        if (k < 0 || k >= p->sizek)
          return 0;
        if (ttisfloat(&p->k[k])) {
          in.kind = LUAR_IR_LOADF; in.a = (uint8_t)a;
          in.nval = fltvalue(&p->k[k]); in.pc = pc;
        }
        else if (ttisstring(&p->k[k])) {
          in.kind = LUAR_IR_KSTR; in.a = (uint8_t)a;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[k]); in.pc = pc;
        }
        else if (ttisboolean(&p->k[k])) {
          in.kind = LUAR_IR_KBOOL; in.a = (uint8_t)a;
          in.nval = ttistrue(&p->k[k]) ? 1.0 : 0.0; in.pc = pc;
        }
        else
          return 0;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_ADDI: {
        if (pend_i64_src >= 0 && pend_i64_addpc < 0 &&
            a == pend_i64_dst && b == pend_i64_dst) {
          pend_i64_delta = (int64_t)GETARG_sC(ins);
          pend_i64_addpc = pc;
          pend_i64_op = 1;
          r = 1;   /* no IR op yet; the fused SETTABLE emits it */
          break;
        }
        TValue *sv = (ir_latest_writer_is(t, b, LUAR_IR_ULOAD) &&
                      known_cval[b].tt_ != 0) ?
                     &known_cval[b] : &base[b];
        /* ADDI/FADDI have different result types, so the operand flavour
        ** must be guarded just like OP_ADD.  Recording with one flavour and
        ** entering with the other used to reinterpret the payload. */
        in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
        in.b = (uint8_t)(ttisfloat(sv) ? LUAR_IR_TAG_FLOAT : LUAR_IR_TAG_INT);
        in.pc = pc;
        if (!luar_trace_ir_emit(t, &in)) return 0;
        if (ttisfloat(sv)) {
          in.kind = LUAR_IR_FADDI; in.a = (uint8_t)a;
          in.b = (uint8_t)b; in.nval = (double)GETARG_sC(ins);
          in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        in.kind = LUAR_IR_ADDI; in.a = (uint8_t)a; in.b = (uint8_t)b;
        in.ival = GETARG_sC(ins); in.pc = pc;
        seen[a] = 1;   /* the trace writes the slot; its tag is the
                       ** producer's, so later reads need no stale guard */
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_SHRI: {
        Instruction nx;
        int event, imm;
        if (pend_i64_src < 0 || pend_i64_addpc >= 0 ||
            a != pend_i64_dst || b != pend_i64_dst)
          return 0;
        if (pc + 1 > backedge)
          return 0;
        nx = p->code[pc + 1];
        if (GET_OPCODE(nx) != OP_MMBINI)
          return 0;
        event = GETARG_C(nx);
        if (event != TM_SHL && event != TM_SHR)
          return 0;
        imm = GETARG_sB(nx);
        /* The opcode direction and the cdata metamethod argument come
        ** from the paired MMBINI; cdata shifts mask the count to 6 bits. */
        pend_i64_delta = (int64_t)imm;
        pend_i64_addpc = pc;
        pend_i64_op = (event == TM_SHL) ? 8 : 9;
        r = 1;
        break;
      }
      case OP_UNM:
      case OP_BNOT: {
        if (pend_i64_src < 0 || pend_i64_addpc >= 0 ||
            a != pend_i64_dst || b != pend_i64_dst)
          return 0;
        /* UNM/BNOT carry no MMBIN: SETTABLE follows directly. */
        pend_i64_delta = 0;
        pend_i64_addpc = pc;
        pend_i64_op = (GET_OPCODE(ins) == OP_UNM) ? 10 : 11;
        r = 1;
        break;
      }
      case OP_ADD:
      case OP_SUB:
      case OP_MUL:
      case OP_DIV:
        if (!seen[b]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
          in.b = (uint8_t)ir_tag(&base[b]); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[b] = 1;
        }
        if (!seen[c]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)c;
          in.b = (uint8_t)ir_tag(&base[c]); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[c] = 1;
        }
        in.kind = (GET_OPCODE(ins) == OP_ADD) ? LUAR_IR_ADD :
                  (GET_OPCODE(ins) == OP_SUB) ? LUAR_IR_SUB :
                  (GET_OPCODE(ins) == OP_MUL) ? LUAR_IR_MUL : LUAR_IR_DIV;
        in.a = (uint8_t)a; in.b = (uint8_t)b; in.c = (uint8_t)c;
        in.pc = pc;
        seen[a] = 1;   /* the trace writes the slot; its tag is the
                       ** producer's, so later reads need no stale guard */
        r = luar_trace_ir_emit(t, &in);
        break;
      case OP_BANDK:
      case OP_BORK:
      case OP_BXORK:
        if (pend_i64_src >= 0 && pend_i64_addpc < 0 &&
            a == pend_i64_dst && b == pend_i64_dst &&
            c >= 0 && c < p->sizek && ttisinteger(&p->k[c])) {
          pend_i64_delta = (int64_t)ivalue(&p->k[c]);
          pend_i64_addpc = pc;
          pend_i64_op = GET_OPCODE(ins) == OP_BANDK ? 5 :
                        GET_OPCODE(ins) == OP_BORK ? 6 : 7;
          r = 1;
          break;
        }
        return 0;
      case OP_ADDK:
      case OP_SUBK:
      case OP_MULK:
      case OP_DIVK:
      case OP_MODK:
      case OP_IDIVK:
        if (GET_OPCODE(ins) == OP_MODK && pend_i64_src >= 0 &&
            pend_i64_addpc < 0 && a == pend_i64_dst && b == pend_i64_dst &&
            c >= 0 && c < p->sizek && ttisinteger(&p->k[c])) {
          pend_i64_delta = (int64_t)ivalue(&p->k[c]);
          pend_i64_addpc = pc;
          pend_i64_op = 4;
          r = 1;
          break;
        }
        if (GET_OPCODE(ins) == OP_IDIVK && pend_i64_src >= 0 &&
            pend_i64_addpc < 0 && a == pend_i64_dst && b == pend_i64_dst &&
            c >= 0 && c < p->sizek && ttisinteger(&p->k[c])) {
          pend_i64_delta = (int64_t)ivalue(&p->k[c]);
          pend_i64_addpc = pc;
          pend_i64_op = 3;
          r = 1;
          break;
        }
        if (GET_OPCODE(ins) == OP_MULK && pend_i64_src >= 0 &&
            pend_i64_addpc < 0 && a == pend_i64_dst && b == pend_i64_dst &&
            c >= 0 && c < p->sizek && ttisinteger(&p->k[c])) {
          pend_i64_delta = (int64_t)ivalue(&p->k[c]);
          pend_i64_addpc = pc;
          pend_i64_op = 2;
          r = 1;
          break;
        }
        if (ttisfloat(&p->k[c])) {
          int bfloat = ir_slot_is_float(t, b, t->nins, 0) ||
                       (!seen[b] && ttisfloat(&base[b]));
          int bint = !bfloat &&
                     (ir_slot_is_int(t, b, t->nins, 0) ||
                      (!seen[b] && ttisinteger(&base[b])));
          int op = GET_OPCODE(ins);
          /* Direct stack int/float sources can be converted explicitly.
          ** A cdata/float producer has no direct tag here; leave it to the
          ** existing MULK + ir_floatify path instead of aborting. */
          if ((bint || bfloat) && (op == OP_ADDK || op == OP_SUBK ||
                                   op == OP_MULK)) {
          /* Never convert a visible slot in place: for an in-place update
          ** of an integer local/loop control the ITOF would change that
          ** slot's visible type.  Fall back to the interpreter instead. */
          if (bint && a == b)
            return 0;
          if (!seen[b]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
            in.b = (uint8_t)ir_tag(&base[b]); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[b] = 1;
          }
          if (bint) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)a;
            in.b = (uint8_t)b; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          memset(&in, 0, sizeof(in));
          if (op == OP_MULK)
            in.kind = LUAR_IR_FMULK;
          else
            in.kind = LUAR_IR_FADDI;   /* SUBK uses the negated constant */
          in.a = (uint8_t)a;
          in.b = (uint8_t)(bint ? a : b);
          in.c = in.b;   /* FMULK verifier requires a valid c operand */
          in.nval = fltvalue(&p->k[c]);
          if (op == OP_SUBK) in.nval = -in.nval;
          in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
          }
        }
        if (!seen[b]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
          in.b = (uint8_t)ir_tag(&base[b]); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[b] = 1;
        }
        in.kind = (GET_OPCODE(ins) == OP_ADDK) ? LUAR_IR_ADDK :
                  (GET_OPCODE(ins) == OP_SUBK) ? LUAR_IR_SUBK :
                  (GET_OPCODE(ins) == OP_MULK) ? LUAR_IR_MULK :
                  (GET_OPCODE(ins) == OP_DIVK) ? LUAR_IR_DIVK :
                  (GET_OPCODE(ins) == OP_MODK) ? LUAR_IR_MODK :
                                                  LUAR_IR_IDIVK;
        in.a = (uint8_t)a; in.b = (uint8_t)b; in.c = (uint8_t)c;
        in.ival = ttisinteger(&p->k[c]) ? ivalue(&p->k[c]) : 0;
        in.nval = ttisfloat(&p->k[c]) ? fltvalue(&p->k[c]) :
                  (double)in.ival;
        in.kfloat = (uint8_t)ttisfloat(&p->k[c]);
        in.pc = pc;
        seen[a] = 1;   /* the trace writes the slot; its tag is the
                       ** producer's, so later reads need no stale guard */
        r = luar_trace_ir_emit(t, &in);
        break;
      case OP_GETTABUP: {
        LClosure *cl = ir_current_closure(L);
        TValue uv, curv;
        TString *sname;
        if (cl == NULL || b < 0 || b >= (int)cl->nupvalues ||
            cl->upvals[b] == NULL || cl->upvals[b]->v.p == NULL ||
            c >= p->sizek || !ttisstring(&p->k[c]))
          return 0;
        uv = *cl->upvals[b]->v.p;
        sname = tsvalue(&p->k[c]);
        if (!ttistable(&uv))
          return 0;
        luaH_getstr((Table *)uv.value_.gc, sname, &curv);
        if (!ttisinteger(&curv) && !ttisfloat(&curv) &&
            !ttisstring(&curv) && !ttisboolean(&curv) &&
            !ttistable(&curv))
          return 0;
        in.kind = LUAR_IR_ULOAD; in.a = (uint8_t)a;
        in.ival = (int64_t)(intptr_t)cl; in.nval = (double)b;
        in.pc = pc;
        if (!luar_trace_ir_emit(t, &in)) return 0;
        in.kind = ttisstring(&curv) ? LUAR_IR_TGETKS :
                  ttisfloat(&curv) ? LUAR_IR_TGETKF :
                  ttisboolean(&curv) ? LUAR_IR_TGETKB :
                  ttistable(&curv) ? LUAR_IR_TGETKT : LUAR_IR_TGETK;
        in.a = (uint8_t)a; in.b = (uint8_t)a;
        in.ival = (int64_t)(intptr_t)sname; in.pc = pc;
        seen[a] = 1;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_GETFIELD: {
        int fk;
        size_t off = 0, fsize = 0;
        if (!ttisstring(&p->k[c])) {
          return 0;
        }
        {
          TValue *tv = (ir_latest_writer_is(t, b, LUAR_IR_ULOAD) &&
                        known_cval[b].tt_ != 0) ?
                       &known_cval[b] : &base[b];
        if (ttistable(tv)) {
          TString *sname = tsvalue(&p->k[c]);
          TValue curv;
          luaH_getstr((Table *)tv->value_.gc, sname, &curv);
          if (!ttisinteger(&curv) && !ttisfloat(&curv) &&
              !ttisstring(&curv) && !ttisboolean(&curv) &&
              !ttistable(&curv))
            return 0;
          if (!seen[b]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[b] = 1;
          }
          in.kind = ttisstring(&curv) ? LUAR_IR_TGETKS :
                    ttisfloat(&curv) ? LUAR_IR_TGETKF :
                    ttisboolean(&curv) ? LUAR_IR_TGETKB :
                    ttistable(&curv) ? LUAR_IR_TGETKT : LUAR_IR_TGETK;
          in.a = (uint8_t)a;
          in.b = (uint8_t)b;
          in.ival = (int64_t)(intptr_t)sname;
          in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        }
        if (pc + 5 <= backedge &&
            luar_ffi_trace_kind(&base[b]) == 3) {
          Instruction r1 = p->code[pc + 1], r2 = p->code[pc + 2];
          Instruction r3 = p->code[pc + 3], r4 = p->code[pc + 4];
          Instruction r5 = p->code[pc + 5];
          size_t poff = 0, pesz = 0;
          int pk = 0;
          if (GET_OPCODE(r1) == OP_ADD && GET_OPCODE(r2) == OP_MMBIN &&
              GET_OPCODE(r3) == OP_ADD && GET_OPCODE(r4) == OP_MMBIN &&
              GET_OPCODE(r5) == OP_GETI &&
              GETARG_A(r1) == a && GETARG_B(r1) == a &&
              GETARG_A(r3) == a && GETARG_B(r3) == a &&
              GETARG_B(r5) == a && GETARG_C(r5) == 0 &&
              GETARG_C(r1) < ns && GETARG_C(r3) < ns &&
              ttisinteger(&base[GETARG_C(r1)]) &&
              ttisinteger(&base[GETARG_C(r3)]) &&
              luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                       &pk, &poff, &pesz)) {
            int da = GETARG_A(r5), k1 = GETARG_C(r1), k2 = GETARG_C(r3);
            if (da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (!seen[k1]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)k1;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[k1] = 1;
            }
            if (!seen[k2]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)k2;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[k2] = 1;
            }
            in.kind = LUAR_IR_ADD; in.a = (uint8_t)a;
            in.b = (uint8_t)k1; in.c = (uint8_t)k2; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
            in.kind = pk == 2 ? LUAR_IR_CPGETF :
                      (pesz == 8 ? LUAR_IR_CPGETI64 : LUAR_IR_CPGETI);
            in.a = (uint8_t)da; in.b = (uint8_t)b; in.c = (uint8_t)a;
            in.ival = (int64_t)poff; in.nval = (double)pesz;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 5;
            break;
          }
        }
        if (pc + 3 <= backedge &&
            luar_ffi_trace_kind(&base[b]) == 3) {
          Instruction q1 = p->code[pc + 1], q2 = p->code[pc + 2];
          if (GET_OPCODE(q1) == OP_ADD && GET_OPCODE(q2) == OP_MMBIN &&
              GETARG_A(q1) == a && GETARG_B(q1) == a &&
              GETARG_C(q1) < ns && ttisinteger(&base[GETARG_C(q1)])) {
            int pp = pc + 3, steps = 0, offsum = 0;
            size_t poff = 0, pesz = 0;
            int pk = 0;
            while (pp + 1 <= backedge) {
              Instruction di = p->code[pp], mi = p->code[pp + 1];
              if (GET_OPCODE(di) == OP_ADDI && GET_OPCODE(mi) == OP_MMBINI &&
                  GETARG_A(di) == a && GETARG_B(di) == a) {
                offsum += GETARG_sC(di);
                pp += 2;
                steps++;
                continue;
              }
              break;
            }
            if (steps > 0 && pp <= backedge &&
                GET_OPCODE(p->code[pp]) == OP_SETI &&
                GETARG_A(p->code[pp]) == a &&
                GETARG_B(p->code[pp]) == 0 &&
                !GETARG_k(p->code[pp]) &&
                luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                         &pk, &poff, &pesz)) {
              int vc = GETARG_C(p->code[pp]), ks = GETARG_C(q1);
              TValue *v = &base[vc];
              if (pk == 1 ? !ttisinteger(v) : !ttisfloat(v)) return 0;
              if (!seen[b]) {
                in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
                in.ival = (int64_t)(intptr_t)base[b].value_.gc;
                in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[b] = 1;
              }
              if (!seen[ks]) {
                in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
                in.b = LUAR_IR_TAG_INT; in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[ks] = 1;
              }
              if (!seen[vc]) {
                in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vc;
                in.b = (uint8_t)(pk == 2 ? LUAR_IR_TAG_FLOAT :
                                            LUAR_IR_TAG_INT);
                in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[vc] = 1;
              }
              in.kind = LUAR_IR_ADDI; in.a = (uint8_t)a;
              in.b = (uint8_t)ks; in.ival = offsum; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[a] = 1;
              in.kind = pk == 2 ? LUAR_IR_CPSETF :
                        (pesz == 8 ? LUAR_IR_CPSETI64 : LUAR_IR_CPSETI);
              in.a = (uint8_t)b; in.b = (uint8_t)a; in.c = (uint8_t)vc;
              in.ival = (int64_t)poff; in.nval = (double)pesz;
              in.pc = pc;
              r = luar_trace_ir_emit(t, &in);
              if (r) pc = pp;
              break;
            }
          }
        }
        if (pc + 3 <= backedge &&
            luar_ffi_trace_kind(&base[b]) == 3) {
          Instruction q1 = p->code[pc + 1], q2 = p->code[pc + 2];
          if (GET_OPCODE(q1) == OP_ADD && GET_OPCODE(q2) == OP_MMBIN &&
              GETARG_A(q1) == a && GETARG_B(q1) == a &&
              GETARG_C(q1) < ns && ttisinteger(&base[GETARG_C(q1)])) {
            int pp = pc + 3, steps = 0, offsum = 0;
            size_t poff = 0, pesz = 0;
            int pk = 0;
            while (pp + 1 <= backedge) {
              Instruction di = p->code[pp], mi = p->code[pp + 1];
              if (GET_OPCODE(di) == OP_ADDI && GET_OPCODE(mi) == OP_MMBINI &&
                  GETARG_A(di) == a && GETARG_B(di) == a) {
                offsum += GETARG_sC(di);
                pp += 2;
                steps++;
                continue;
              }
              break;
            }
            if (steps > 0 && pp <= backedge &&
                GET_OPCODE(p->code[pp]) == OP_GETI &&
                GETARG_B(p->code[pp]) == a &&
                GETARG_C(p->code[pp]) == 0 &&
                luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                         &pk, &poff, &pesz)) {
              int da = GETARG_A(p->code[pp]), ks = GETARG_C(q1);
              if (da >= ns) return 0;
              if (!seen[b]) {
                in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
                in.ival = (int64_t)(intptr_t)base[b].value_.gc;
                in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[b] = 1;
              }
              if (!seen[ks]) {
                in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
                in.b = LUAR_IR_TAG_INT; in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[ks] = 1;
              }
              in.kind = LUAR_IR_ADDI; in.a = (uint8_t)a;
              in.b = (uint8_t)ks; in.ival = offsum; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[a] = 1;
              in.kind = pk == 2 ? LUAR_IR_CPGETF :
                        (pesz == 8 ? LUAR_IR_CPGETI64 : LUAR_IR_CPGETI);
              in.a = (uint8_t)da; in.b = (uint8_t)b; in.c = (uint8_t)a;
              in.ival = (int64_t)poff; in.nval = (double)pesz;
              in.pc = pc;
              seen[da] = 1;
              r = luar_trace_ir_emit(t, &in);
              if (r) pc = pp;
              break;
            }
          }
        }
        if (pc + 7 <= backedge) {
          Instruction a1 = p->code[pc + 1], m1 = p->code[pc + 2];
          Instruction a2 = p->code[pc + 3], m2 = p->code[pc + 4];
          Instruction a3 = p->code[pc + 5], m3 = p->code[pc + 6];
          Instruction g2 = p->code[pc + 7];
          size_t poff = 0, pesz = 0;
          int pk = 0;
          if (GET_OPCODE(a1) == OP_ADD && GET_OPCODE(m1) == OP_MMBIN &&
              GET_OPCODE(a2) == OP_ADDI && GET_OPCODE(a3) == OP_ADDI &&
              GET_OPCODE(m2) == OP_MMBINI && GET_OPCODE(m3) == OP_MMBINI &&
              GET_OPCODE(g2) == OP_GETI &&
              GETARG_A(a1) == a && GETARG_B(a1) == a &&
              GETARG_A(a2) == a && GETARG_B(a2) == a &&
              GETARG_A(a3) == a && GETARG_B(a3) == a &&
              GETARG_B(g2) == a && GETARG_C(g2) == 0 &&
              GETARG_C(a1) < ns && ttisinteger(&base[GETARG_C(a1)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                       &pk, &poff, &pesz)) {
            int da = GETARG_A(g2), ks = GETARG_C(a1);
            int offsum = GETARG_sC(a2) + GETARG_sC(a3);
            if (da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (!seen[ks]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[ks] = 1;
            }
            in.kind = LUAR_IR_ADDI; in.a = (uint8_t)a;
            in.b = (uint8_t)ks; in.ival = offsum; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
            in.kind = pk == 2 ? LUAR_IR_CPGETF :
                      (pesz == 8 ? LUAR_IR_CPGETI64 : LUAR_IR_CPGETI);
            in.a = (uint8_t)da; in.b = (uint8_t)b; in.c = (uint8_t)a;
            in.ival = (int64_t)poff; in.nval = (double)pesz;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 7;
            break;
          }
        }
        if (pc + 3 <= backedge) {
          Instruction ai = p->code[pc + 1], mi = p->code[pc + 2];
          Instruction gi = p->code[pc + 3];
          size_t poff = 0, pesz = 0;
          int pk = 0;
          if (pc + 5 <= backedge) {
            Instruction q1 = p->code[pc + 1], q2 = p->code[pc + 2];
            Instruction q3 = p->code[pc + 3], q4 = p->code[pc + 4];
            Instruction q5 = p->code[pc + 5];
            if (GET_OPCODE(q1) == OP_ADD && GET_OPCODE(q2) == OP_MMBIN &&
                GET_OPCODE(q3) == OP_ADDI && GET_OPCODE(q4) == OP_MMBINI &&
                GET_OPCODE(q5) == OP_SETI &&
                GETARG_A(q1) == a && GETARG_B(q1) == a &&
                GETARG_A(q3) == a && GETARG_B(q3) == a &&
                GETARG_A(q5) == a && GETARG_B(q5) == 0 &&
                !GETARG_k(q5) &&
                GETARG_C(q1) < ns && ttisinteger(&base[GETARG_C(q1)]) &&
                luar_ffi_trace_kind(&base[b]) == 3 &&
                luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                         &pk, &poff, &pesz)) {
              int vc = GETARG_C(q5), ks = GETARG_C(q1);
              TValue *v = &base[vc];
              if (pk == 1 ? !ttisinteger(v) : !ttisfloat(v)) return 0;
              if (!seen[b]) {
                in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
                in.ival = (int64_t)(intptr_t)base[b].value_.gc;
                in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[b] = 1;
              }
              if (!seen[ks]) {
                in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
                in.b = LUAR_IR_TAG_INT; in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[ks] = 1;
              }
              if (!seen[vc]) {
                in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vc;
                in.b = (uint8_t)(pk == 2 ? LUAR_IR_TAG_FLOAT :
                                            LUAR_IR_TAG_INT);
                in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[vc] = 1;
              }
              in.kind = LUAR_IR_ADDI; in.a = (uint8_t)a;
              in.b = (uint8_t)ks; in.ival = GETARG_sC(q3); in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[a] = 1;
              in.kind = pk == 2 ? LUAR_IR_CPSETF :
                        (pesz == 8 ? LUAR_IR_CPSETI64 : LUAR_IR_CPSETI);
              in.a = (uint8_t)b; in.b = (uint8_t)a; in.c = (uint8_t)vc;
              in.ival = (int64_t)poff; in.nval = (double)pesz;
              in.pc = pc;
              r = luar_trace_ir_emit(t, &in);
              if (r) pc += 5;
              break;
            }
            if (GET_OPCODE(q1) == OP_ADD && GET_OPCODE(q2) == OP_MMBIN &&
                GET_OPCODE(q3) == OP_ADDI && GET_OPCODE(q4) == OP_MMBINI &&
                GET_OPCODE(q5) == OP_GETI &&
                GETARG_A(q1) == a && GETARG_B(q1) == a &&
                GETARG_A(q3) == a && GETARG_B(q3) == a &&
                GETARG_B(q5) == a && GETARG_C(q5) == 0 &&
                GETARG_C(q1) < ns && ttisinteger(&base[GETARG_C(q1)]) &&
                luar_ffi_trace_kind(&base[b]) == 3 &&
                luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                         &pk, &poff, &pesz)) {
              int da = GETARG_A(q5), ks = GETARG_C(q1);
              if (da >= ns) return 0;
              if (!seen[b]) {
                in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
                in.ival = (int64_t)(intptr_t)base[b].value_.gc;
                in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[b] = 1;
              }
              if (!seen[ks]) {
                in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
                in.b = LUAR_IR_TAG_INT; in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[ks] = 1;
              }
              in.kind = LUAR_IR_ADDI; in.a = (uint8_t)a;
              in.b = (uint8_t)ks; in.ival = GETARG_sC(q3); in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[a] = 1;
              in.kind = pk == 2 ? LUAR_IR_CPGETF :
                        (pesz == 8 ? LUAR_IR_CPGETI64 : LUAR_IR_CPGETI);
              in.a = (uint8_t)da; in.b = (uint8_t)b; in.c = (uint8_t)a;
              in.ival = (int64_t)poff; in.nval = (double)pesz;
              in.pc = pc;
              seen[da] = 1;
              r = luar_trace_ir_emit(t, &in);
              if (r) pc += 5;
              break;
            }
          }
          if (GET_OPCODE(ai) == OP_ADD && GET_OPCODE(mi) == OP_MMBIN &&
              GET_OPCODE(gi) == OP_SETI &&
              GETARG_A(ai) == a && GETARG_B(ai) == a &&
              GETARG_A(gi) == a && GETARG_B(gi) == 0 &&
              !GETARG_k(gi) &&
              GETARG_C(ai) < ns && ttisinteger(&base[GETARG_C(ai)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                       &pk, &poff, &pesz)) {
            int vc = GETARG_C(gi), ks = GETARG_C(ai);
            TValue *v = &base[vc];
            if (pk == 1 ? !ttisinteger(v) : !ttisfloat(v)) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (!seen[ks]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[ks] = 1;
            }
            if (!seen[vc]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vc;
              in.b = (uint8_t)(pk == 2 ? LUAR_IR_TAG_FLOAT : LUAR_IR_TAG_INT);
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[vc] = 1;
            }
            in.kind = pk == 2 ? LUAR_IR_CPSETF :
                      (pesz == 8 ? LUAR_IR_CPSETI64 : LUAR_IR_CPSETI);
            in.a = (uint8_t)b; in.b = (uint8_t)ks; in.c = (uint8_t)vc;
            in.ival = (int64_t)poff; in.nval = (double)pesz;
            in.pc = pc;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 3;
            break;
          }
          if (GET_OPCODE(ai) == OP_ADD && GET_OPCODE(mi) == OP_MMBIN &&
              GET_OPCODE(gi) == OP_GETI &&
              GETARG_A(ai) == a && GETARG_B(ai) == a &&
              GETARG_B(gi) == a && GETARG_C(gi) == 0 &&
              GETARG_C(ai) < ns && ttisinteger(&base[GETARG_C(ai)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                       &pk, &poff, &pesz)) {
            int da = GETARG_A(gi), ks = GETARG_C(ai);
            if (da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (!seen[ks]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[ks] = 1;
            }
            in.kind = pk == 2 ? LUAR_IR_CPGETF :
                      (pesz == 8 ? LUAR_IR_CPGETI64 : LUAR_IR_CPGETI);
            in.a = (uint8_t)da; in.b = (uint8_t)b; in.c = (uint8_t)ks;
            in.ival = (int64_t)poff; in.nval = (double)pesz;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 3;
            break;
          }
          if (GET_OPCODE(ai) == OP_ADDI &&
              GET_OPCODE(mi) == OP_MMBINI &&
              GET_OPCODE(gi) == OP_GETTABLE &&
              GETARG_B(gi) == a && GETARG_A(ai) == GETARG_C(gi) &&
              GETARG_B(ai) < ns && ttisinteger(&base[GETARG_B(ai)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                       &pk, &poff, &pesz)) {
            int dest = GETARG_A(ai), da = GETARG_A(gi);
            int ks = GETARG_B(ai);
            if (dest >= ns || da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (!seen[ks]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[ks] = 1;
            }
            in.kind = LUAR_IR_ADDI; in.a = (uint8_t)dest;
            in.b = (uint8_t)ks; in.ival = GETARG_sC(ai); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[dest] = 1;
            in.kind = pk == 2 ? LUAR_IR_CPGETF :
                      (pesz == 8 ? LUAR_IR_CPGETI64 : LUAR_IR_CPGETI);
            in.a = (uint8_t)da; in.b = (uint8_t)b; in.c = (uint8_t)dest;
            in.ival = (int64_t)poff; in.nval = (double)pesz;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 3;
            break;
          }
        }
        if (pc + 2 <= backedge) {
          Instruction ai = p->code[pc + 1], gi = p->code[pc + 2];
          size_t poff = 0, pesz = 0;
          int pk = 0;
          if (GET_OPCODE(ai) == OP_ADDI &&
              GET_OPCODE(gi) == OP_GETTABLE &&
              GETARG_B(gi) == a && GETARG_A(ai) == GETARG_C(gi) &&
              GETARG_B(ai) < ns && ttisinteger(&base[GETARG_B(ai)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                       &pk, &poff, &pesz)) {
            int dest = GETARG_A(ai), da = GETARG_A(gi);
            int ks = GETARG_B(ai);
            if (dest >= ns || da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (!seen[ks]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)ks;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[ks] = 1;
            }
            in.kind = LUAR_IR_ADDI; in.a = (uint8_t)dest;
            in.b = (uint8_t)ks; in.ival = GETARG_sC(ai); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[dest] = 1;
            in.kind = pk == 2 ? LUAR_IR_CPGETF :
                      (pesz == 8 ? LUAR_IR_CPGETI64 : LUAR_IR_CPGETI);
            in.a = (uint8_t)da; in.b = (uint8_t)b; in.c = (uint8_t)dest;
            in.ival = (int64_t)poff; in.nval = (double)pesz;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 2;
            break;
          }
        }
        if (pc + 1 <= backedge) {
          Instruction nxi = p->code[pc + 1];
          size_t poff = 0, pesz = 0;
          int pk = 0;
          if (GET_OPCODE(nxi) == OP_SETTABLE && GETARG_A(nxi) == a &&
              ttisinteger(&base[GETARG_B(nxi)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                       &pk, &poff, &pesz)) {
            int kc = GETARG_B(nxi);
            int vc = GETARG_C(nxi);
            TValue *v = &base[vc];
            if (pk == 1 ? !ttisinteger(v) : !ttisfloat(v)) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (!seen[kc]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)kc;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[kc] = 1;
            }
            if (!seen[vc]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vc;
              in.b = (uint8_t)(pk == 2 ? LUAR_IR_TAG_FLOAT : LUAR_IR_TAG_INT);
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[vc] = 1;
            }
            in.kind = pk == 2 ? LUAR_IR_CPSETF :
                      (pesz == 8 ? LUAR_IR_CPSETI64 : LUAR_IR_CPSETI);
            in.a = (uint8_t)b; in.b = (uint8_t)kc; in.c = (uint8_t)vc;
            in.ival = (int64_t)poff;
            in.nval = (double)pesz;
            in.pc = pc;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc++;
            break;
          }
          if (GET_OPCODE(nxi) == OP_GETTABLE && GETARG_B(nxi) == a &&
              GETARG_C(nxi) < ns && ttisinteger(&base[GETARG_C(nxi)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_ptr_field(&base[b], getstr(tsvalue(&p->k[c])),
                                       &pk, &poff, &pesz)) {
            int da = GETARG_A(nxi);
            int kc = GETARG_C(nxi);
            if (da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (!seen[kc]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)kc;
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[kc] = 1;
            }
            in.kind = pk == 2 ? LUAR_IR_CPGETF :
                      (pesz == 8 ? LUAR_IR_CPGETI64 : LUAR_IR_CPGETI);
            in.a = (uint8_t)da; in.b = (uint8_t)b; in.c = (uint8_t)kc;
            in.ival = (int64_t)poff;
            in.nval = (double)pesz;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc++;
            break;
          }
        }
        if (pc + 1 <= backedge && luar_ffi_trace_kind(&base[b]) == 3) {
          const char *names[8];
          int chain = 1, cur = a, pp = pc;
          names[0] = getstr(tsvalue(&p->k[c]));
          while (chain < 8 && pp + 1 <= backedge) {
            Instruction nx = p->code[pp + 1];
            int kc;
            if (GET_OPCODE(nx) != OP_GETFIELD || GETARG_B(nx) != cur)
              break;
            kc = GETARG_C(nx);
            if (kc >= p->sizek || !ttisstring(&p->k[kc]))
              break;
            names[chain] = getstr(tsvalue(&p->k[kc]));
            cur = GETARG_A(nx);
            chain++;
            pp++;
          }
          if (chain >= 2 &&
              luar_ffi_trace_fieldn(&base[b], names, chain, &fk, &off,
                                    &fsize)) {
            if (cur >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            in.kind = LUAR_IR_CGETFIELD; in.a = (uint8_t)cur;
            in.b = (uint8_t)b; in.c = (uint8_t)fk;
            in.ival = (int64_t)off;
            in.nval = (double)fsize;
            in.pc = pc;
            seen[cur] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += chain - 1;
            break;
          }
        }
        if (pc + 1 <= backedge && luar_ffi_trace_kind(&base[b]) == 3) {
          const char *names[8];
          int chain = 1, cur = a, pp = pc;
          names[0] = getstr(tsvalue(&p->k[c]));
          while (chain < 8 && pp + 1 <= backedge) {
            Instruction nx = p->code[pp + 1];
            if (GET_OPCODE(nx) == OP_GETFIELD && GETARG_B(nx) == cur) {
              int kc = GETARG_C(nx);
              if (kc >= p->sizek || !ttisstring(&p->k[kc]))
                break;
              names[chain] = getstr(tsvalue(&p->k[kc]));
              cur = GETARG_A(nx);
              chain++;
              pp++;
              continue;
            }
            if (GET_OPCODE(nx) == OP_SETFIELD && GETARG_A(nx) == cur) {
              int kc = GETARG_B(nx), isk = GETARG_k(nx), vc = GETARG_C(nx);
              TValue *v = isk ? &p->k[vc] : &base[vc];
              if (kc >= p->sizek || !ttisstring(&p->k[kc]))
                break;
              names[chain] = getstr(tsvalue(&p->k[kc]));
              if (!luar_ffi_trace_fieldn(&base[b], names, chain + 1,
                                         &fk, &off, &fsize))
                break;
              if (fk == 1 ? !ttisinteger(v) : !ttisfloat(v))
                return 0;
              if (!seen[b]) {
                in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
                in.ival = (int64_t)(intptr_t)base[b].value_.gc;
                in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[b] = 1;
              }
              if (isk) {
                in.kind = LUAR_IR_CSETFIELDK; in.a = (uint8_t)b;
                in.b = (uint8_t)fsize; in.c = (uint8_t)fk;
                in.ival = (int64_t)off;
                in.nval = fk == 1 ? (double)ivalue(v) : fltvalue(v);
                in.pc = pc;
                r = luar_trace_ir_emit(t, &in);
                if (r) pc += chain;
                break;
              }
              if (!seen[vc]) {
                in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vc;
                in.b = (uint8_t)(fk == 2 ? LUAR_IR_TAG_FLOAT :
                                          LUAR_IR_TAG_INT);
                in.pc = pc;
                if (!luar_trace_ir_emit(t, &in)) return 0;
                seen[vc] = 1;
              }
              in.kind = LUAR_IR_CSETFIELD; in.a = (uint8_t)b;
              in.b = (uint8_t)vc; in.c = (uint8_t)fk;
              in.ival = (int64_t)off;
              in.nval = (double)fsize;
              in.pc = pc;
              r = luar_trace_ir_emit(t, &in);
              if (r) pc += chain;
              break;
            }
            break;
          }
          if (r == 1 && pc > pp)
            break;
        }
        if (pc + 3 <= backedge) {
          Instruction q1 = p->code[pc + 1], q2 = p->code[pc + 2];
          Instruction q3 = p->code[pc + 3];
          if (GET_OPCODE(q1) == OP_GETFIELD && GETARG_B(q1) == a &&
              GETARG_C(q1) < p->sizek && ttisstring(&p->k[GETARG_C(q1)]) &&
              GET_OPCODE(q2) == OP_GETFIELD &&
              GETARG_B(q2) == GETARG_A(q1) &&
              GETARG_C(q2) < p->sizek && ttisstring(&p->k[GETARG_C(q2)]) &&
              GET_OPCODE(q3) == OP_SETFIELD &&
              GETARG_A(q3) == GETARG_A(q2) &&
              GETARG_B(q3) < p->sizek && ttisstring(&p->k[GETARG_B(q3)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_field4(&base[b], getstr(tsvalue(&p->k[c])),
                                    getstr(tsvalue(&p->k[GETARG_C(q1)])),
                                    getstr(tsvalue(&p->k[GETARG_C(q2)])),
                                    getstr(tsvalue(&p->k[GETARG_B(q3)])),
                                    &fk, &off, &fsize)) {
            int isk = GETARG_k(q3);
            int vc = GETARG_C(q3);
            TValue *v = isk ? &p->k[vc] : &base[vc];
            if (fk == 1 ? !ttisinteger(v) : !ttisfloat(v)) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (isk) {
              in.kind = LUAR_IR_CSETFIELDK; in.a = (uint8_t)b;
              in.b = (uint8_t)fsize; in.c = (uint8_t)fk;
              in.ival = (int64_t)off;
              in.nval = fk == 1 ? (double)ivalue(v) : fltvalue(v);
              in.pc = pc;
              r = luar_trace_ir_emit(t, &in);
              if (r) pc += 3;
              break;
            }
            if (!seen[vc]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vc;
              in.b = (uint8_t)(fk == 2 ? LUAR_IR_TAG_FLOAT : LUAR_IR_TAG_INT);
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[vc] = 1;
            }
            in.kind = LUAR_IR_CSETFIELD; in.a = (uint8_t)b;
            in.b = (uint8_t)vc; in.c = (uint8_t)fk;
            in.ival = (int64_t)off;
            in.nval = (double)fsize;
            in.pc = pc;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 3;
            break;
          }
          if (GET_OPCODE(q1) == OP_GETFIELD && GETARG_B(q1) == a &&
              GETARG_C(q1) < p->sizek && ttisstring(&p->k[GETARG_C(q1)]) &&
              GET_OPCODE(q2) == OP_GETFIELD &&
              GETARG_B(q2) == GETARG_A(q1) &&
              GETARG_C(q2) < p->sizek && ttisstring(&p->k[GETARG_C(q2)]) &&
              GET_OPCODE(q3) == OP_GETFIELD &&
              GETARG_B(q3) == GETARG_A(q2) &&
              GETARG_C(q3) < p->sizek && ttisstring(&p->k[GETARG_C(q3)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_field4(&base[b], getstr(tsvalue(&p->k[c])),
                                    getstr(tsvalue(&p->k[GETARG_C(q1)])),
                                    getstr(tsvalue(&p->k[GETARG_C(q2)])),
                                    getstr(tsvalue(&p->k[GETARG_C(q3)])),
                                    &fk, &off, &fsize)) {
            int da = GETARG_A(q3);
            if (da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            in.kind = LUAR_IR_CGETFIELD; in.a = (uint8_t)da;
            in.b = (uint8_t)b; in.c = (uint8_t)fk;
            in.ival = (int64_t)off;
            in.nval = (double)fsize;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 3;
            break;
          }
        }
        if (pc + 2 <= backedge) {
          Instruction n1i = p->code[pc + 1], n2i = p->code[pc + 2];
          if (GET_OPCODE(n1i) == OP_GETFIELD &&
              GETARG_B(n1i) == a &&
              GETARG_C(n1i) < p->sizek &&
              ttisstring(&p->k[GETARG_C(n1i)]) &&
              GET_OPCODE(n2i) == OP_SETFIELD &&
              GETARG_A(n2i) == GETARG_A(n1i) &&
              GETARG_B(n2i) < p->sizek &&
              ttisstring(&p->k[GETARG_B(n2i)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_field3(&base[b], getstr(tsvalue(&p->k[c])),
                                    getstr(tsvalue(&p->k[GETARG_C(n1i)])),
                                    getstr(tsvalue(&p->k[GETARG_B(n2i)])),
                                    &fk, &off, &fsize)) {
            int isk = GETARG_k(n2i);
            int vc = GETARG_C(n2i);
            TValue *v = isk ? &p->k[vc] : &base[vc];
            if (fk == 1 ? !ttisinteger(v) : !ttisfloat(v)) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (isk) {
              in.kind = LUAR_IR_CSETFIELDK; in.a = (uint8_t)b;
              in.b = (uint8_t)fsize; in.c = (uint8_t)fk;
              in.ival = (int64_t)off;
              in.nval = fk == 1 ? (double)ivalue(v) : fltvalue(v);
              in.pc = pc;
              r = luar_trace_ir_emit(t, &in);
              if (r) pc += 2;
              break;
            }
            if (!seen[vc]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vc;
              in.b = (uint8_t)(fk == 2 ? LUAR_IR_TAG_FLOAT : LUAR_IR_TAG_INT);
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[vc] = 1;
            }
            in.kind = LUAR_IR_CSETFIELD; in.a = (uint8_t)b;
            in.b = (uint8_t)vc; in.c = (uint8_t)fk;
            in.ival = (int64_t)off;
            in.nval = (double)fsize;
            in.pc = pc;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 2;
            break;
          }
          if (GET_OPCODE(n1i) == OP_GETFIELD &&
              GETARG_B(n1i) == a &&
              GETARG_C(n1i) < p->sizek &&
              ttisstring(&p->k[GETARG_C(n1i)]) &&
              GET_OPCODE(n2i) == OP_GETFIELD &&
              GETARG_B(n2i) == GETARG_A(n1i) &&
              GETARG_C(n2i) < p->sizek &&
              ttisstring(&p->k[GETARG_C(n2i)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_field3(&base[b], getstr(tsvalue(&p->k[c])),
                                    getstr(tsvalue(&p->k[GETARG_C(n1i)])),
                                    getstr(tsvalue(&p->k[GETARG_C(n2i)])),
                                    &fk, &off, &fsize)) {
            int da = GETARG_A(n2i);
            if (da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            in.kind = LUAR_IR_CGETFIELD; in.a = (uint8_t)da;
            in.b = (uint8_t)b; in.c = (uint8_t)fk;
            in.ival = (int64_t)off;
            in.nval = (double)fsize;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc += 2;
            break;
          }
        }
        if (pc + 1 <= backedge) {
          Instruction nx = p->code[pc + 1];
          if (GET_OPCODE(nx) == OP_SETFIELD && GETARG_A(nx) == a &&
              GETARG_B(nx) < p->sizek &&
              ttisstring(&p->k[GETARG_B(nx)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_field2(&base[b], getstr(tsvalue(&p->k[c])),
                                    getstr(tsvalue(&p->k[GETARG_B(nx)])),
                                    &fk, &off, &fsize)) {
            int isk = GETARG_k(nx);
            int vc = GETARG_C(nx);
            TValue *v = isk ? &p->k[vc] : &base[vc];
            if (fk == 1 ? !ttisinteger(v) : !ttisfloat(v)) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            if (isk) {
              in.kind = LUAR_IR_CSETFIELDK; in.a = (uint8_t)b;
              in.b = (uint8_t)fsize; in.c = (uint8_t)fk;
              in.ival = (int64_t)off;
              in.nval = fk == 1 ? (double)ivalue(v) : fltvalue(v);
              in.pc = pc;
              r = luar_trace_ir_emit(t, &in);
              if (r) pc++;
              break;
            }
            if (!seen[vc]) {
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vc;
              in.b = (uint8_t)(fk == 2 ? LUAR_IR_TAG_FLOAT : LUAR_IR_TAG_INT);
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[vc] = 1;
            }
            in.kind = LUAR_IR_CSETFIELD; in.a = (uint8_t)b;
            in.b = (uint8_t)vc; in.c = (uint8_t)fk;
            in.ival = (int64_t)off;
            in.nval = (double)fsize;
            in.pc = pc;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc++;
            break;
          }
          if (GET_OPCODE(nx) == OP_GETFIELD && GETARG_B(nx) == a &&
              GETARG_C(nx) < p->sizek &&
              ttisstring(&p->k[GETARG_C(nx)]) &&
              luar_ffi_trace_kind(&base[b]) == 3 &&
              luar_ffi_trace_field2(&base[b], getstr(tsvalue(&p->k[c])),
                                    getstr(tsvalue(&p->k[GETARG_C(nx)])),
                                    &fk, &off, &fsize)) {
            int da = GETARG_A(nx);
            if (da >= ns) return 0;
            if (!seen[b]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
              in.ival = (int64_t)(intptr_t)base[b].value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[b] = 1;
            }
            in.kind = LUAR_IR_CGETFIELD; in.a = (uint8_t)da;
            in.b = (uint8_t)b; in.c = (uint8_t)fk;
            in.ival = (int64_t)off;
            in.nval = (double)fsize;
            in.pc = pc;
            seen[da] = 1;
            r = luar_trace_ir_emit(t, &in);
            if (r) pc++;
            break;
          }
        }
        {
          int tracked = ir_latest_writer_is(t, b, LUAR_IR_ULOAD) &&
                        known_cval[b].tt_ != 0;
          TValue *cdv = tracked ? &known_cval[b] : &base[b];
          if (luar_ffi_trace_kind(cdv) > 0 &&
              luar_ffi_trace_field(cdv, getstr(tsvalue(&p->k[c])),
                                   &fk, &off, &fsize)) {
          if (!seen[b] || tracked) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
            in.ival = (int64_t)(intptr_t)cdv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[b] = 1;
          }
          in.kind = LUAR_IR_CGETFIELD; in.a = (uint8_t)a;
          in.b = (uint8_t)b; in.c = (uint8_t)fk;
          in.ival = (int64_t)off;
          in.nval = (double)fsize;
          in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
          }
        }
        return 0;
      }
      case OP_GETTABLE: {
        /* A pending int64 load is only materialized by the fused
        ** GETTABLE/SETTABLE pair.  A second GETTABLE would silently drop
        ** the first value, so reject the trace instead of overwriting it. */
        if (pend_i64_src >= 0)
          return 0;
        if (c >= 0 && c < ns && ttisinteger(&base[c])) {
          TValue *stv = (ir_latest_writer_is(t, b, LUAR_IR_ULOAD) &&
                         known_cval[b].tt_ != 0) ? &known_cval[b] : &base[b];
          if (luar_ffi_trace_i64_array(stv)) {
            pend_i64_src = b;
            pend_i64_key = c;
            pend_i64_dst = a;
            pend_i64_pc = pc;
            pend_i64_delta = 0;
            pend_i64_addpc = -1;
            pend_i64_op = 0;
            r = 1;   /* emitted by the following SETTABLE */
            break;
          }
        }
        int tracked = ir_latest_writer_is(t, b, LUAR_IR_ULOAD) &&
                      known_cval[b].tt_ != 0;
        TValue *cdv = tracked ? &known_cval[b] : &base[b];
        int fk = luar_ffi_trace_kind(cdv);
        if (fk > 0) {
          if (!seen[b] || tracked) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)b;
            in.ival = (int64_t)(intptr_t)cdv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[b] = 1;
          }
          if (!seen[c]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)c;
            in.b = LUAR_IR_TAG_INT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[c] = 1;
          }
          in.kind = fk == 2 ? LUAR_IR_CGETF : LUAR_IR_CGETI;
          in.a = (uint8_t)a; in.b = (uint8_t)b;
          in.c = (uint8_t)c; in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!seen[b]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
          in.b = (uint8_t)ir_tag(&base[b]); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[b] = 1;
        }
        /* TGET's helper takes an integer key.  A float/string/bool key
        ** would be passed as its raw payload; keep those on the
        ** interpreter instead of inventing a different key. */
        if (!ttisinteger(&base[c]))
          return 0;
        /* Always guard the key at the TGET point: seen[c] may record a
        ** guard emitted for an earlier boolean/string producer, while the
        ** integer helper below would use the key payload as a raw index. */
        in.kind = LUAR_IR_GUARD; in.a = (uint8_t)c;
        in.b = LUAR_IR_TAG_INT; in.pc = pc;
        if (!luar_trace_ir_emit(t, &in)) return 0;
        seen[c] = 1;
        in.kind = LUAR_IR_TGET; in.a = (uint8_t)a; in.b = (uint8_t)b;
        in.c = (uint8_t)c; in.pc = pc;
        {
          TValue *tt = ttistable(&known_cval[b]) ?
                       &known_cval[b] : &base[b];
          double fv;
          if (ttistable(tt) && ttisinteger(&base[c]) &&
              luar_trace_tgetf_generic(tt, ivalue(&base[c]), &fv))
            in.kind = LUAR_IR_TGETF;
        }
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_SETTABUP: {
        int idx = a;
        int kc = b, kv = c;
        if (idx < 0 || kc < 0 || kc >= p->sizek || !ttisstring(&p->k[kc]))
          return 0;
        if (!TESTARG_k(ins)) {
          if (c >= ns || ttisnil(&base[c]))
            return 0;
          in.kind = LUAR_IR_TSETUPKV; in.a = (uint8_t)idx;
          in.b = (uint8_t)c;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[kc]); in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (kv >= p->sizek)
          return 0;
        if (ttisnil(&p->k[kv])) {
          in.kind = LUAR_IR_TSETUPKN; in.a = (uint8_t)idx;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[kc]); in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (ttisfloat(&p->k[kv])) {
          in.kind = LUAR_IR_TSETUPKF; in.a = (uint8_t)idx;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[kc]);
          in.nval = fltvalue(&p->k[kv]);
        }
        else if (ttisinteger(&p->k[kv])) {
          uint64_t bits;
          int64_t iv = (int64_t)ivalue(&p->k[kv]);
          memcpy(&bits, &iv, sizeof(bits));
          in.kind = LUAR_IR_TSETUPKI; in.a = (uint8_t)idx;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[kc]);
          memcpy(&in.nval, &bits, sizeof(bits));
        }
        else if (ttisboolean(&p->k[kv])) {
          in.kind = LUAR_IR_TSETUPKB; in.a = (uint8_t)idx;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[kc]);
          in.nval = ttistrue(&p->k[kv]) ? 1.0 : 0.0;
        }
        else if (ttisstring(&p->k[kv])) {
          uint64_t bits;
          TString *vs = tsvalue(&p->k[kv]);
          memcpy(&bits, &vs, sizeof(bits));
          in.kind = LUAR_IR_TSETUPKS; in.a = (uint8_t)idx;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[kc]);
          memcpy(&in.nval, &bits, sizeof(bits));
        }
        else
          return 0;
        in.pc = pc;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_SETFIELD: {
        int fk, isk = GETARG_k(ins);
        size_t off = 0, fsize = 0;
        TValue *v = isk ? &p->k[c] : &base[c];
        if (!ttisstring(&p->k[b])) return 0;
        if (luar_ffi_trace_kind(&base[a]) == 3 &&
            luar_ffi_trace_field(&base[a], getstr(tsvalue(&p->k[b])),
                                 &fk, &off, &fsize) &&
            (fk == 1 ? ttisinteger(v) : ttisfloat(v))) {
          if (!seen[a]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)a;
            in.ival = (int64_t)(intptr_t)base[a].value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          if (isk) {
            in.kind = LUAR_IR_CSETFIELDK; in.a = (uint8_t)a;
            in.b = (uint8_t)fsize; in.c = (uint8_t)fk;
            in.ival = (int64_t)off;
            in.nval = fk == 1 ? (double)ivalue(v) : fltvalue(v);
            in.pc = pc;
            r = luar_trace_ir_emit(t, &in);
            break;
          }
          if (!seen[c]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)c;
            in.b = (uint8_t)(fk == 2 ? LUAR_IR_TAG_FLOAT : LUAR_IR_TAG_INT);
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[c] = 1;
          }
          in.kind = LUAR_IR_CSETFIELD; in.a = (uint8_t)a;
          in.b = (uint8_t)c; in.c = (uint8_t)fk;
          in.ival = (int64_t)off;
          in.nval = (double)fsize;
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (isk && ttisinteger(v)) {
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          uint64_t bits;
          int64_t iv = (int64_t)ivalue(v);
          memcpy(&bits, &iv, sizeof(bits));
          in.kind = LUAR_IR_TSETKK; in.a = (uint8_t)a;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          memcpy(&in.nval, &bits, sizeof(bits));
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (isk && ttisfloat(v)) {
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          in.kind = LUAR_IR_TSETKKF; in.a = (uint8_t)a;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          in.nval = fltvalue(v); in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (isk && ttisstring(v)) {
          uint64_t bits;
          TString *vs = tsvalue(v);
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          memcpy(&bits, &vs, sizeof(bits));
          in.kind = LUAR_IR_TSETKKS; in.a = (uint8_t)a;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          memcpy(&in.nval, &bits, sizeof(bits));
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!isk && ttisinteger(v)) {
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          if (!seen[c]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)c;
            in.b = LUAR_IR_TAG_INT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[c] = 1;
          }
          in.kind = LUAR_IR_TSETK; in.a = (uint8_t)a;
          in.b = (uint8_t)c;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (isk && ttisboolean(v)) {
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          in.kind = LUAR_IR_TSETKB; in.a = (uint8_t)a;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          in.nval = ttistrue(v) ? 1.0 : 0.0; in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!isk && ttisboolean(v)) {
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          in.kind = LUAR_IR_TSETKDB; in.a = (uint8_t)a;
          in.b = (uint8_t)c;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!isk && ttistable(v)) {
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          in.kind = LUAR_IR_TSETKT; in.a = (uint8_t)a;
          in.b = (uint8_t)c;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!isk && ttisstring(v)) {
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          in.kind = LUAR_IR_TSETKS; in.a = (uint8_t)a;
          in.b = (uint8_t)c;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!isk && ttisfloat(v)) {
          if (!seen[a]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
            in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          if (!seen[c]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)c;
            in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[c] = 1;
          }
          in.kind = LUAR_IR_TSETKF; in.a = (uint8_t)a;
          in.b = (uint8_t)c;
          in.ival = (int64_t)(intptr_t)tsvalue(&p->k[b]);
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        return 0;
      }
      case OP_SETI: {
        int key = GETARG_B(ins), vs = GETARG_C(ins);
        if (key < 0 || vs >= ns || GETARG_k(ins))
          return 0;
        if (!ttisinteger(&base[vs]) &&
            ir_find_arg_int(p, pc - 1, vs, base) < 0)
          return 0;
        if (!seen[a]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
          in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[a] = 1;
        }
        if (!seen[vs]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vs;
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[vs] = 1;
        }
        in.kind = LUAR_IR_TSETI; in.a = (uint8_t)a;
        in.b = (uint8_t)vs; in.ival = key; in.pc = pc;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_GETI: {
        int key = GETARG_C(ins);
        if (b >= ns || key < 0)
          return 0;
        if (!seen[b]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
          in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[b] = 1;
        }
        in.kind = LUAR_IR_TGETI; in.a = (uint8_t)a;
        in.b = (uint8_t)b; in.ival = key; in.pc = pc;
        seen[a] = 1;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_SETTABLE: {
        if (pend_i64_src >= 0 && pend_i64_addpc >= 0) {
          int uns;
          {
            TValue *dv = (ir_latest_writer_is(t, a, LUAR_IR_ULOAD) &&
                          known_cval[a].tt_ != 0) ? &known_cval[a] : &base[a];
            TValue *sv = (ir_latest_writer_is(t, pend_i64_src, LUAR_IR_ULOAD) &&
                          known_cval[pend_i64_src].tt_ != 0) ?
                         &known_cval[pend_i64_src] : &base[pend_i64_src];
            if (!ttisfulluserdata(dv) || !ttisfulluserdata(sv) ||
                dv->value_.gc != sv->value_.gc)
              return 0;
            uns = luar_ffi_trace_i64_unsigned(sv);
          }
          int gap = (pend_i64_op == 10 || pend_i64_op == 11) ? 1 : 2;
          if (TESTARG_k(ins) || pc != pend_i64_addpc + gap ||
              b != pend_i64_key || c < 0 || c >= ns || c != pend_i64_dst)
            return 0;
          in.kind = (pend_i64_op == 2) ? LUAR_IR_CMULI64 :
                    (pend_i64_op == 3) ? (uns ? LUAR_IR_CUDIVI64 :
                                                 LUAR_IR_CDIVI64) :
                    (pend_i64_op == 4) ? (uns ? LUAR_IR_CUMODI64 :
                                                 LUAR_IR_CMODI64) :
                    (pend_i64_op == 5) ? LUAR_IR_CBANDI64 :
                    (pend_i64_op == 6) ? LUAR_IR_CBORI64 :
                    (pend_i64_op == 7) ? LUAR_IR_CBXORI64 :
                    (pend_i64_op == 8) ? LUAR_IR_CSHLI64 :
                    (pend_i64_op == 9) ? LUAR_IR_CSHRI64 :
                    (pend_i64_op == 10) ? LUAR_IR_CNEGI64 :
                    (pend_i64_op == 11) ? LUAR_IR_CBNOTI64 :
                                         LUAR_IR_CADDI64;
          in.a = (uint8_t)pend_i64_src;
          /* 64-bit constants travel in ival: a double cannot represent
          ** every int64 value exactly. */
          in.b = (uint8_t)pend_i64_key; in.ival = pend_i64_delta;
          in.pc = pend_i64_pc;
          pend_i64_src = -1; pend_i64_key = -1;
          pend_i64_dst = -1; pend_i64_pc = -1;
          pend_i64_delta = 0; pend_i64_addpc = -1; pend_i64_op = 0;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (pend_i64_src >= 0) {
          /* Fuse only the canonical `dst[k] = src[k]` shape: the store
          ** must immediately follow the load and store the loaded
          ** register itself.  Anything else (a constant value, an
          ** arithmetic result, an intervening instruction) keeps using
          ** the missing load slot, so reject the trace. */
          if (TESTARG_k(ins) || pc != pend_i64_pc + 1 ||
              c < 0 || c >= ns || c != pend_i64_dst ||
              b != pend_i64_key || !luar_ffi_trace_i64_array(&base[a]))
            return 0;
          in.kind = LUAR_IR_CCPYI64; in.a = (uint8_t)a;
          in.b = (uint8_t)pend_i64_src; in.c = (uint8_t)pend_i64_key;
          /* On helper failure the interpreter must redo the load too. */
          in.pc = pend_i64_pc;
          pend_i64_src = -1; pend_i64_key = -1;
          pend_i64_dst = -1; pend_i64_pc = -1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!TESTARG_k(ins) && c >= 0 && c < ns &&
            ttisinteger(&base[b]) && ttisinteger(&base[c]) &&
            luar_ffi_trace_i64_array(&base[a])) {
          TValue *av = (ir_latest_writer_is(t, a, LUAR_IR_ULOAD) &&
                        known_cval[a].tt_ != 0) ? &known_cval[a] : &base[a];
          if (luar_ffi_trace_i64_array(av)) {
            in.kind = LUAR_IR_CSETI64; in.a = (uint8_t)a;
            in.b = (uint8_t)b; in.c = (uint8_t)c; in.pc = pc;
            r = luar_trace_ir_emit(t, &in);
            break;
          }
        }
        if (ttistable(&base[a]) &&
            ((Table *)base[a].value_.gc)->metatable == NULL &&
            TESTARG_k(ins) && b < ns && c < p->sizek &&
            ttisboolean(&p->k[c])) {
          in.kind = LUAR_IR_TSETDYN_KB; in.a = (uint8_t)a;
          in.b = (uint8_t)b;
          in.ival = ttistrue(&p->k[c]) ? 1 : 0; in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (ttistable(&base[a]) &&
            ((Table *)base[a].value_.gc)->metatable == NULL &&
            TESTARG_k(ins) && b < ns && c < p->sizek &&
            ttisinteger(&p->k[c])) {
          uint64_t bits;
          int64_t iv = (int64_t)ivalue(&p->k[c]);
          memcpy(&bits, &iv, sizeof(bits));
          in.kind = LUAR_IR_TSETDYN_KI; in.a = (uint8_t)a;
          in.b = (uint8_t)b; memcpy(&in.nval, &bits, sizeof(bits));
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (ttistable(&base[a]) &&
            ((Table *)base[a].value_.gc)->metatable == NULL &&
            TESTARG_k(ins) && b < ns && c < p->sizek &&
            ttisstring(&p->k[c])) {
          uint64_t bits;
          TString *vs = tsvalue(&p->k[c]);
          memcpy(&bits, &vs, sizeof(bits));
          in.kind = LUAR_IR_TSETDYN_KS; in.a = (uint8_t)a;
          in.b = (uint8_t)b; memcpy(&in.nval, &bits, sizeof(bits));
          in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (ttistable(&base[a]) &&
            ((Table *)base[a].value_.gc)->metatable == NULL &&
            TESTARG_k(ins) && b < ns && c < p->sizek &&
            ttisfloat(&p->k[c])) {
          in.kind = LUAR_IR_TSETDYN_KF; in.a = (uint8_t)a;
          in.b = (uint8_t)b; in.nval = fltvalue(&p->k[c]); in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!TESTARG_k(ins) && ttistable(&base[a]) &&
            ((Table *)base[a].value_.gc)->metatable == NULL &&
            b < ns && c < ns &&
            (ttisfloat(&base[c]) || ttistable(&base[c]) ||
             ttisstring(&base[c]) || ttisboolean(&base[c]) ||
             (ttisinteger(&base[c]) &&
              (((Table *)base[a].value_.gc)->asize > 0 ||
               ((Table *)base[a].value_.gc)->node != NULL)))) {
          in.kind = LUAR_IR_TSETDYN; in.a = (uint8_t)a;
          in.b = (uint8_t)b; in.c = (uint8_t)c; in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        int fk = luar_ffi_trace_kind(&base[a]);
        if (fk > 0 && ttisinteger(&base[b]) &&
            (fk == 1 ? ttisinteger(&base[c]) : ttisfloat(&base[c]))) {
          if (!seen[a]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)a;
            in.ival = (int64_t)(intptr_t)base[a].value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a] = 1;
          }
          if (!seen[b]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
            in.b = LUAR_IR_TAG_INT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[b] = 1;
          }
          if (!seen[c]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)c;
            in.b = (uint8_t)(fk == 2 ? LUAR_IR_TAG_FLOAT : LUAR_IR_TAG_INT);
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[c] = 1;
          }
          in.kind = fk == 2 ? LUAR_IR_CSETF : LUAR_IR_CSETI;
          in.a = (uint8_t)a; in.b = (uint8_t)b;
          in.c = (uint8_t)c; in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        /* RK(C) is a constant value, not a stack slot.  This path has no
        ** constant-value store op (nil would delete the key), so leave the
        ** instruction to the interpreter instead of treating the constant
        ** index as a register. */
        if (TESTARG_k(ins))
          return 0;
        /* The generic TSET helper takes an integer key; a string/float/bool
        ** key would be used as its raw payload.  Non-integer keys stay on
        ** the interpreter (the dynamic path above only accepts tables
        ** without a metatable). */
        if (!ttisinteger(&base[b]))
          return 0;
        if (!seen[a]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
          in.b = (uint8_t)ir_tag(&base[a]); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[a] = 1;
        }
        if (!seen[b]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)b;
          in.b = (uint8_t)ir_tag(&base[b]); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[b] = 1;
        }
        if (!seen[c]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)c;
          in.b = (uint8_t)ir_tag(&base[c]); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[c] = 1;
        }
        in.kind = LUAR_IR_TSET; in.a = (uint8_t)a; in.b = (uint8_t)b;
        in.c = (uint8_t)c; in.pc = pc;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_MMBIN:
      case OP_MMBINI:
      case OP_MMBINK:
        if (pend_i64_src >= 0 && pend_i64_addpc >= 0) {
          r = 1;
          break;
        }
        r = 1;
        break;
      case OP_NEWTABLE: {
        unsigned nb = GETARG_vB(ins), nc = GETARG_vC(ins);
        if (suffix || partial || TESTARG_k(ins))
          return 0;
        in.kind = LUAR_IR_TNEW; in.a = (uint8_t)a;
        in.ival = (int64_t)nc;
        in.nval = nb > 0 ? (double)(1u << (nb - 1)) : 0.0;
        in.pc = pc;
        seen[a] = 1;
        r = luar_trace_ir_emit(t, &in);
        if (r) pc++;   /* skip the paired EXTRAARG */
        break;
      }
      case OP_SETLIST: {
        int n = GETARG_vB(ins), last = GETARG_vC(ins);
        int j;
        if (suffix || partial || n <= 0 || a + n >= ns)
          return 0;
        if (TESTARG_k(ins)) {
          if (pc + 1 > backedge ||
              GET_OPCODE(p->code[pc + 1]) != OP_EXTRAARG)
            return 0;
          last = GETARG_Ax(p->code[pc + 1]);
          pc++;
        }
        if (!seen[a]) {
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)a;
          in.b = LUAR_IR_TAG_TABLE; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          seen[a] = 1;
        }
        last += n;
        for (j = 1; j <= n; j++) {
          int vs = a + j;
          int vk;
          if (ttisinteger(&base[vs]))
            vk = LUAR_IR_TSETI;
          else if (ttisfloat(&base[vs]))
            vk = LUAR_IR_TSETIF;
          else if (ttisstring(&base[vs]))
            vk = LUAR_IR_TSETIS;
          else if (ttisboolean(&base[vs]))
            vk = LUAR_IR_TSETIB;
          else if (ttistable(&base[vs]))
            vk = LUAR_IR_TSETIT;
          else
            return 0;
          if (vk == LUAR_IR_TSETI && !seen[vs]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)vs;
            in.b = LUAR_IR_TAG_INT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[vs] = 1;
          }
          in.kind = (uint8_t)vk; in.a = (uint8_t)a;
          in.b = (uint8_t)vs; in.ival = last - n + j; in.pc = pc;
          r = luar_trace_ir_emit(t, &in);
          if (!r) return 0;
        }
        break;
      }
      case OP_EXTRAARG:
        r = 1;
        break;
      case OP_LEN: {
        if (b >= ns)
          return 0;
        if (ttistable(&base[b])) {
          in.kind = LUAR_IR_TLEN; in.a = (uint8_t)a;
          in.b = (uint8_t)b; in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (!ttisstring(&base[b]))
          return 0;
        in.kind = LUAR_IR_STRLEN; in.a = (uint8_t)a;
        in.b = (uint8_t)b; in.pc = pc;
        seen[a] = 1;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_CONCAT: {
        int n = GETARG_B(ins);
        if (n < 2 || n > 32 || a + n > ns)
          return 0;
        in.kind = (n == 2) ? LUAR_IR_CONCAT2 :
                  (n == 3) ? LUAR_IR_CONCAT3 : LUAR_IR_CONCATN;
        in.a = (uint8_t)a; in.ival = n; in.pc = pc;
        seen[a] = 1;
        r = luar_trace_ir_emit(t, &in);
        break;
      }
      case OP_CALL: {
        int mark = t->nins;
        int64_t iv1 = 0, iv2 = 0;
        int fs = fn_src[a] >= 0 ? fn_src[a] : a;
        int use_known = known[a] &&
                        ir_latest_writer_is(t, a, LUAR_IR_ULOAD);
        TValue *fv = use_known ? &known_fn[a] : &base[fs];
        TValue *fn = fv;
        /* A cdata function no scalar-call op can inline may return
        ** int64/uint64 cdata or an aggregate; a generic call-exit
        ** continuation would then treat that cdata as a Lua value.  Keep
        ** the whole loop interpreted instead. */
        if (luar_ffi_trace_call_unsupported(fv))
          return 0;
        int inline_ok = (c == 2 && (b == 2 || b == 3 || b == 4) &&
                         a + b - 1 < ns && ttisLclosure(fv) &&
                         ttisinteger(&base[a + 1]) &&
                         (b == 2 || ttisinteger(&base[a + 2])) &&
                         (b < 4 || ttisinteger(&base[a + 3])));
        if (b == 1 && c == 2 && luar_ffi_trace_ccall0_kind(fv) == 2) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_CCALL0D; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 1 && c == 2 && luar_ffi_trace_ccall0_kind(fv) == 1) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_CCALL0I; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 2 && c == 2 && a + 1 < ns &&
            ir_call_arg_is_int(p, pc, a + 1, base) &&
            !ir_last_op_writes_float(t, a + 1) &&
            luar_ffi_trace_ccall1di_kind(fv) == 1) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL1DI; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1); in.pc = pc;
          seen[a] = 1;
          in.kind = LUAR_IR_CCALL1DI; /* keep op */
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 2 && c == 2 && a + 1 < ns &&
            luar_ffi_trace_ccall1dd_kind(fv) == 1 &&
            ir_slot_is_int(t, a + 1, t->nins, 0)) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 1);
          in.b = (uint8_t)(a + 1); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL1DD; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1); in.pc = pc;
          seen[a] = 1; seen[a + 1] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 2 && c == 2 && a + 1 < ns &&
            (ir_call_arg_is_double(p, pc, a + 1, base) ||
             ir_last_op_writes_float(t, a + 1)) &&
            luar_ffi_trace_ccall1dd_kind(fv) == 1) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          /* The argument producer (MOVE/LOADK or the CGETF/CPGETF/
          ** CGETFIELD last op) has already executed here, so this guard
          ** checks the value the helper is about to read. */
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL1DD; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1); in.pc = pc;
          seen[a] = 1;
          seen[a + 1] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2ii_kind(fv) == 1) {
          int q2 = ir_find_arg_int(p, pc - 1, a + 2, base);
          int q1 = q2 >= 0 ? ir_find_arg_int(p, q2 - 1, a + 1, base) : -1;
          if (q1 >= 0) {
            if (!seen[fs]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
              in.ival = (int64_t)(intptr_t)fv->value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[fs] = 1;
            }
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
            in.b = LUAR_IR_TAG_INT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
            in.b = LUAR_IR_TAG_INT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            in.kind = LUAR_IR_CCALL2II; in.a = (uint8_t)a;
            in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
            in.ival = (int64_t)(a + 2); in.pc = pc;
            seen[a] = 1;
            r = luar_trace_ir_emit(t, &in);
            break;
          }
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2df_kind(fv) == 1 &&
            (ir_find_arg_double(p, pc - 1, a + 2, base) >= 0 ||
             ir_slot_is_float(t, a + 2, t->nins, 0)) &&
            (ir_find_arg_double(p, pc - 2, a + 1, base) >= 0 ||
             ir_slot_is_float(t, a + 1, t->nins, 0) ||
             ir_slot_is_int(t, a + 1, t->nins, 0))) {
          int i1 = ir_slot_is_int(t, a + 1, t->nins, 0);
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          if (i1) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 1);
            in.b = (uint8_t)(a + 1); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2DF; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2fd_kind(fv) == 1 &&
            (ir_find_arg_double(p, pc - 1, a + 2, base) >= 0 ||
             ir_slot_is_float(t, a + 2, t->nins, 0) ||
             ir_slot_is_int(t, a + 2, t->nins, 0)) &&
            (ir_find_arg_double(p, pc - 2, a + 1, base) >= 0 ||
             ir_slot_is_float(t, a + 1, t->nins, 0))) {
          int i2 = ir_slot_is_int(t, a + 2, t->nins, 0);
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          if (i2) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 2);
            in.b = (uint8_t)(a + 2); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2FD; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2if_kind(fv) == 1 &&
            (ir_call_args_if(p, pc, a + 1, base) ||
             ir_slot_is_float(t, a + 2, t->nins, 0))) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2IF; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2fi_kind(fv) == 1 &&
            (ir_call_args_fi(p, pc, a + 1, base) ||
             ir_slot_is_float(t, a + 1, t->nins, 0))) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2FI; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2id_kind(fv) == 1 &&
            (ir_call_args_id(p, pc, a + 1, base) ||
             ir_slot_is_float(t, a + 2, t->nins, 0) ||
             ir_slot_is_int(t, a + 2, t->nins, 0))) {
          int i2 = ir_slot_is_int(t, a + 2, t->nins, 0);
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          if (i2) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 2);
            in.b = (uint8_t)(a + 2); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2ID; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2di_kind(fv) == 1) {
          int q2 = ir_find_arg_int(p, pc - 1, a + 2, base);
          int q1 = -1, q1i = 0;
          if (q2 >= 0) {
            if (ir_find_arg_double(p, q2 - 1, a + 1, base) >= 0 ||
                ir_slot_is_float(t, a + 1, t->nins, 0))
              q1 = 1;
            else if (ir_slot_is_int(t, a + 1, t->nins, 0)) {
              q1 = 1; q1i = 1;
            }
          }
          if (q1 >= 0) {
            if (!seen[fs]) {
              in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
              in.ival = (int64_t)(intptr_t)fv->value_.gc;
              in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[fs] = 1;
            }
            if (q1i) {
              in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 1);
              in.b = (uint8_t)(a + 1); in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
            }
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
            in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
            in.b = LUAR_IR_TAG_INT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            in.kind = LUAR_IR_CCALL2DI; in.a = (uint8_t)a;
            in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
            in.ival = (int64_t)(a + 2); in.pc = pc;
            seen[a] = 1;
            r = luar_trace_ir_emit(t, &in);
            break;
          }
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2ff_kind(fv) == 1 &&
            ir_slot_const_int(t, a + 1, known_cval, &iv1) &&
            ir_slot_is_float(t, a + 2, t->nins, 0)) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_LOADF; in.a = (uint8_t)(a + 1);
          in.nval = (double)iv1; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2FF; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2ff_kind(fv) == 1 &&
            ir_slot_is_float(t, a + 1, t->nins, 0) &&
            ir_slot_const_int(t, a + 2, known_cval, &iv2)) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_LOADF; in.a = (uint8_t)(a + 2);
          in.nval = (double)iv2; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2FF; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2ff_kind(fv) == 1 &&
            ir_slot_const_int(t, a + 1, known_cval, &iv1) &&
            ir_slot_const_int(t, a + 2, known_cval, &iv2)) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_LOADF; in.a = (uint8_t)(a + 1);
          in.nval = (double)iv1; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_LOADF; in.a = (uint8_t)(a + 2);
          in.nval = (double)iv2; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2FF; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            luar_ffi_trace_ccall2ff_kind(fv) == 1 &&
            (ir_slot_is_int(t, a + 1, t->nins, 0) ||
             ir_slot_is_float(t, a + 1, t->nins, 0)) &&
            (ir_slot_is_int(t, a + 2, t->nins, 0) ||
             ir_slot_is_float(t, a + 2, t->nins, 0))) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 1);
          in.b = (uint8_t)(a + 1); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 2);
          in.b = (uint8_t)(a + 2); in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2FF; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            (ir_call_args2_are_double(p, pc, a + 1, a + 2, base) ||
             (ir_slot_is_float(t, a + 1, t->nins, 0) &&
              ir_slot_is_float(t, a + 2, t->nins, 0))) &&
            luar_ffi_trace_ccall2ff_kind(fv) == 1) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2FF; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 3 && c == 2 && a + 2 < ns &&
            (ir_call_args2_are_double(p, pc, a + 1, a + 2, base) ||
             (ir_slot_is_float(t, a + 1, t->nins, 0) &&
              ir_slot_is_float(t, a + 2, t->nins, 0))) &&
            luar_ffi_trace_ccall2dd_kind(fv) == 1) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL2DD; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2); in.pc = pc;
          seen[a] = 1;
          seen[a + 1] = 1;
          seen[a + 2] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 4 && c == 2 && a + 3 < ns &&
            luar_ffi_trace_ccall3idd_kind(fv) == 1 &&
            (ir_slot_is_float(t, a + 2, t->nins, 0) ||
             ir_slot_is_int(t, a + 2, t->nins, 0)) &&
            (ir_slot_is_float(t, a + 3, t->nins, 0) ||
             ir_slot_is_int(t, a + 3, t->nins, 0))) {
          int i2 = ir_slot_is_int(t, a + 2, t->nins, 0);
          int i3 = ir_slot_is_int(t, a + 3, t->nins, 0);
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          if (i2) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 2);
            in.b = (uint8_t)(a + 2); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          if (i3) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 3);
            in.b = (uint8_t)(a + 3); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 3);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL3IDD; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 2);
          in.ival = (int64_t)(a + 1) | ((int64_t)(a + 3) << 8);
          in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 4 && c == 2 && a + 3 < ns &&
            luar_ffi_trace_ccall3did_kind(fv) == 1 &&
            (ir_slot_is_float(t, a + 1, t->nins, 0) ||
             ir_slot_is_int(t, a + 1, t->nins, 0)) &&
            ir_slot_is_float(t, a + 3, t->nins, 0)) {
          int i1 = ir_slot_is_int(t, a + 1, t->nins, 0);
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          if (i1) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 1);
            in.b = (uint8_t)(a + 1); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 3);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL3DID; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2) | ((int64_t)(a + 3) << 8);
          in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 4 && c == 2 && a + 3 < ns &&
            luar_ffi_trace_ccall3ddi_kind(fv) == 1 &&
            (ir_call_args_ddi(p, pc, a + 1, base) ||
             ((ir_slot_is_float(t, a + 1, t->nins, 0) ||
               ir_slot_is_int(t, a + 1, t->nins, 0)) &&
              (ir_slot_is_float(t, a + 2, t->nins, 0) ||
               ir_slot_is_int(t, a + 2, t->nins, 0))))) {
          int i1 = ir_slot_is_int(t, a + 1, t->nins, 0);
          int i2 = ir_slot_is_int(t, a + 2, t->nins, 0);
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          if (i1) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 1);
            in.b = (uint8_t)(a + 1); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          if (i2) {
            in.kind = LUAR_IR_ITOF; in.a = (uint8_t)(a + 2);
            in.b = (uint8_t)(a + 2); in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 3);
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL3DDI; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2) | ((int64_t)(a + 3) << 8);
          in.pc = pc;
          seen[a] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 4 && c == 2 && a + 3 < ns &&
            (ir_call_args3_are_double(p, pc, a + 1, a + 2, a + 3, base) ||
             (ir_slot_is_float(t, a + 1, t->nins, 0) &&
              ir_slot_is_float(t, a + 2, t->nins, 0) &&
              ir_slot_is_float(t, a + 3, t->nins, 0))) &&
            luar_ffi_trace_ccall3dd_kind(fv) == 1) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 3);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL3DD; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1);
          in.ival = (int64_t)(a + 2) | ((int64_t)(a + 3) << 8);
          in.pc = pc;
          seen[a] = 1;
          seen[a + 1] = 1;
          seen[a + 2] = 1;
          seen[a + 3] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 2 && c == 2 && a + 1 < ns &&
            (ir_call_arg_is_double(p, pc, a + 1, base) ||
             ir_last_op_writes_float(t, a + 1)) &&
            luar_ffi_trace_ccall1ff_kind(fv) == 1) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL1FF; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1); in.pc = pc;
          seen[a] = 1;
          seen[a + 1] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (b == 2 && c == 2 && a + 1 < ns &&
            ir_call_arg_is_int(p, pc, a + 1, base) &&
            luar_ffi_trace_ccall1_kind(fv) == 1) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          /* The preceding LOADI/ADDI/MOVE has executed by this point in
          ** the emitted trace; guard the *runtime* argument type before
          ** reading its payload. */
          in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
          in.b = LUAR_IR_TAG_INT; in.pc = pc;
          if (!luar_trace_ir_emit(t, &in)) return 0;
          in.kind = LUAR_IR_CCALL1I; in.a = (uint8_t)a;
          in.b = (uint8_t)fs; in.c = (uint8_t)(a + 1); in.pc = pc;
          seen[a] = 1;
          seen[a + 1] = 1;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        if (inline_ok) {
          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc;
            in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          {
            int gi;
            for (gi = 1; gi < b; gi++) {
              if (seen[a + gi]) continue;
              in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + gi);
              in.b = LUAR_IR_TAG_INT; in.pc = pc;
              if (!luar_trace_ir_emit(t, &in)) return 0;
              seen[a + gi] = 1;
            }
          }
          if (b == 2 ? (inline_leaf_call(t, a, fn, pc) ||
                        inline_leaf_call_uv(t, a, fn, pc) ||
                        inline_leaf_call_uv2(t, a, fn, pc) ||
                        inline_leaf_call_uv2rev(t, a, fn, pc))
                     : b == 3 ? (inline_leaf_call2(t, a, fn, pc) ||
                                 inline_leaf_call_uv2arg(t, a, fn, pc) ||
                                 inline_leaf_call_uv2argprod(t, a, fn, pc) ||
                                 inline_leaf_call_uv2argprod2(t, a, fn, pc) ||
                                 inline_leaf_call_uv2arg2uv(t, a, fn, pc))
                              : (inline_leaf_call3(t, a, fn, pc) ||
                                 inline_leaf_call3uv(t, a, fn, pc) ||
                                 inline_leaf_call3uv2(t, a, fn, pc) ||
                                 inline_leaf_call3uvprod(t, a, fn, pc) ||
                                 inline_leaf_call3uv3op(t, a, fn, pc))) {
            seen[a] = 1;
            r = 1;
            break;
          }
        }
        if (c == 2 && b == 3 && a + 2 < ns &&
            ttisLclosure(fv) && ttisfloat(&base[a + 1]) &&
            ttisfloat(&base[a + 2])) {

          if (!seen[fs]) {
            in.kind = LUAR_IR_CGUARD; in.a = (uint8_t)fs;
            in.ival = (int64_t)(intptr_t)fv->value_.gc; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[fs] = 1;
          }
          if (!seen[a + 1]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 1);
            in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a + 1] = 1;
          }
          if (!seen[a + 2]) {
            in.kind = LUAR_IR_GUARD; in.a = (uint8_t)(a + 2);
            in.b = LUAR_IR_TAG_FLOAT; in.pc = pc;
            if (!luar_trace_ir_emit(t, &in)) return 0;
            seen[a + 2] = 1;
          }
          if (inline_leaf_call2f(t, a, fn, pc)) {
            seen[a] = 1;
            r = 1;
            break;
          }
        }
        if (!partial || pc <= start || b == 0) {
          return 0;
        }
        t->nins = mark;   /* discard speculative inline guards */
        in.kind = LUAR_IR_CALLEXIT; in.pc = pc;
        if (!luar_trace_ir_emit(t, &in)) return 0;
        t->partial = 1;
        if (callpc != NULL) *callpc = pc;
        seen[a] = 1;
        partial_done = 1;
        r = 1;
        break;
      }
      case OP_TFORCALL:
        /* Only the single TFORCALL that ends the traced body is supported;
        ** a nested generic-for loop stays on the interpreter. */
        if (tfor_a < 0 || pc != backedge - 1)
          return 0;
        if (tfor_cstep) {
          in.kind = LUAR_IR_TFORCSTEP; in.a = (uint8_t)tfor_a;
          in.b = (uint8_t)tfor_nres; in.c = 0; in.pc = pc;
          in.ival = 0; in.nval = 0.0; in.kfloat = 0;
          r = luar_trace_ir_emit(t, &in);
          break;
        }
        in.kind = LUAR_IR_TFORNEXT; in.a = (uint8_t)tfor_a;
        in.b = (uint8_t)tfor_nres; in.pc = pc;
        in.c = (uint8_t)tfor_width;
        in.kfloat = 0;
        in.ival = (int64_t)tfor_mode | ((int64_t)tfor_kind << 8) |
                  ((int64_t)tfor_width << 16) | ((int64_t)tfor_uns << 24);
        in.nval = 0.0;
        r = luar_trace_ir_emit(t, &in);
        break;
      case OP_TFORLOOP:
        if (tfor_a < 0 || pc != backedge)
          return 0;
        sawloop = 1;
        r = 1;
        break;
      case OP_FORLOOP: {
        /* LUAR: after FORPREP the control triplet is uniformly integer
        ** (count/step/index) or uniformly float (limit/step/index); a
        ** mixed triplet cannot occur.  Both forms are traced: the emitter
        ** picks the exact Lua step semantics from kfloat.  Reject any
        ** other tag shape instead of reinterpreting payload bytes. */
        int ctl_int = ttisinteger(&base[a]) &&
                      ttisinteger(&base[a + 1]) &&
                      ttisinteger(&base[a + 2]);
        int ctl_flt = ttisfloat(&base[a]) &&
                      ttisfloat(&base[a + 1]) &&
                      ttisfloat(&base[a + 2]);
        if (!ctl_int && !ctl_flt)
          return 0;
        in.kind = LUAR_IR_FORLOOP; in.a = (uint8_t)a; in.pc = pc;
        in.kfloat = (uint8_t)ctl_flt;
        r = luar_trace_ir_emit(t, &in);
        sawloop = 1;
        break;
      }
      default:
        return 0;
    }
    if (!r) return 0;
    if (partial_done || GET_OPCODE(ins) == OP_FORLOOP ||
        GET_OPCODE(ins) == OP_TFORLOOP)
      break;
  }
  memset(&in, 0, sizeof(in));
  if (t->partial) {
    in.kind = LUAR_IR_RET; in.pc = backedge + 1;
    return luar_trace_ir_emit(t, &in);
  }
  if (pend_i64_src >= 0)
    return 0;
  if (!sawloop)
    return 0;
  if (!luar_trace_ir_snapshot(&ex, backedge + 1, base, ns))
    return 0;
  if (!luar_trace_ir_add_exit(t, &ex))
    return 0;
  in.kind = LUAR_IR_EXIT; in.a = 0; in.pc = backedge + 1;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  in.kind = LUAR_IR_RET; in.pc = backedge + 1;
  if (!luar_trace_ir_emit(t, &in)) return 0;
  return luar_trace_ir_verify(t, NULL, 0);
}


int luar_trace_ir_selftest (void) {
  LuaR_TraceIR t;
  LuaR_IRIns in;
  LuaR_IRExitState ex;
  TValue base[4];
  char err[64];
  memset(base, 0, sizeof(base));
  setivalue(&base[0], 41);
  setfltvalue(&base[1], 1.5);
  luar_trace_ir_init(&t, NULL, 10, 4, 1);
  memset(&in, 0, sizeof(in));
  in.kind = LUAR_IR_SLOAD; in.a = 2; in.b = 0; in.pc = 10;
  if (!luar_trace_ir_emit(&t, &in)) return 0;
  in.kind = LUAR_IR_GUARD; in.a = 2; in.b = LUAR_IR_TAG_INT;
  if (!luar_trace_ir_emit(&t, &in)) return 0;
  in.kind = LUAR_IR_ADD; in.a = 3; in.b = 2; in.c = 2;
  if (!luar_trace_ir_emit(&t, &in)) return 0;
  if (!luar_trace_ir_snapshot(&ex, 11, base, 2)) return 0;
  if (!luar_trace_ir_add_exit(&t, &ex)) return 0;
  in.kind = LUAR_IR_EXIT; in.a = 0;
  if (!luar_trace_ir_emit(&t, &in)) return 0;
  in.kind = LUAR_IR_RET;
  if (!luar_trace_ir_emit(&t, &in)) return 0;
  if (!luar_trace_ir_verify(&t, err, sizeof(err))) return 0;
  base[0].tt_ = LUA_VNIL;
  if (base[0].tt_ == LUA_VNUMINT) return 0;
  if (!luar_trace_ir_restore(&ex, base)) return 0;
  if (!ttisinteger(&base[0]) || ivalue(&base[0]) != 41) return 0;
  /* The snapshot must keep the collectable bit for heap values. */
  base[0].tt_ = ctb(LUA_VTABLE);
  base[0].value_.p = (void *)(uintptr_t)0x1234;
  if (!luar_trace_ir_snapshot(&ex, 12, base, 1)) return 0;
  base[0].tt_ = LUA_VNIL;
  base[0].value_.p = NULL;
  if (!luar_trace_ir_restore(&ex, base)) return 0;
  if (rawtt(&base[0]) != ctb(LUA_VTABLE) ||
      base[0].value_.p != (void *)(uintptr_t)0x1234)
    return 0;
  in.kind = LUAR_IR_SLOAD; in.a = 4; in.b = 0;
  if (!luar_trace_ir_emit(&t, &in)) return 0;
  if (luar_trace_ir_verify(&t, err, sizeof(err))) return 0;  /* bad slot */
  return 1;
}
