/*
** tests/ffi/helper.c -- small C library used by the FFI tests.
**
** It provides layout probes (sizeof/offsetof), struct-by-value entry
** points and a qsort wrapper with a C comparator.  Only the C standard
** library is used.  Built at test time by tests/ffi/build_helper.sh.
*/

#include <errno.h>
#include <stdarg.h>
#include <stddef.h>
#include <string.h>
#include <stdlib.h>

struct Pair { int a; int b; };
struct Big { char c; double d; long n; };
struct Nested { struct Pair p; int z; };
struct Bits { unsigned char a; unsigned short b; unsigned int c; };
struct PtrPair { struct Pair *p; int tag; };
union Val { int i; double d; };
struct WithArray { int a[3]; };
struct WithUnion { int t; union { int i; double d; } u; };
struct Multi {
  int x;
  int y;
  char name[8];
  struct { short s; unsigned char b; } sub;
};
struct Outer {
  int tag;
  union { int i; double d; };
  struct { int a; int b; };
};


int size_Pair (void) { return (int)sizeof(struct Pair); }
int off_Pair_b (void) { return (int)offsetof(struct Pair, b); }
int size_Big (void) { return (int)sizeof(struct Big); }
int off_Big_c (void) { return (int)offsetof(struct Big, c); }
int off_Big_d (void) { return (int)offsetof(struct Big, d); }
int off_Big_n (void) { return (int)offsetof(struct Big, n); }
int size_Nested (void) { return (int)sizeof(struct Nested); }
int off_Nested_p (void) { return (int)offsetof(struct Nested, p); }
int off_Nested_z (void) { return (int)offsetof(struct Nested, z); }
int size_Bits (void) { return (int)sizeof(struct Bits); }
int off_Bits_b (void) { return (int)offsetof(struct Bits, b); }
int off_Bits_c (void) { return (int)offsetof(struct Bits, c); }
int size_PtrPair (void) { return (int)sizeof(struct PtrPair); }
int off_PtrPair_p (void) { return (int)offsetof(struct PtrPair, p); }
int off_PtrPair_tag (void) { return (int)offsetof(struct PtrPair, tag); }
int size_Val (void) { return (int)sizeof(union Val); }
int off_Val_i (void) { return (int)offsetof(union Val, i); }
int off_Val_d (void) { return (int)offsetof(union Val, d); }
int size_WithArray (void) { return (int)sizeof(struct WithArray); }
int size_WithUnion (void) { return (int)sizeof(struct WithUnion); }
int off_WithUnion_u (void) { return (int)offsetof(struct WithUnion, u); }
int size_Multi (void) { return (int)sizeof(struct Multi); }
int off_Multi_x (void) { return (int)offsetof(struct Multi, x); }
int off_Multi_y (void) { return (int)offsetof(struct Multi, y); }
int off_Multi_name (void) { return (int)offsetof(struct Multi, name); }
int off_Multi_sub (void) { return (int)offsetof(struct Multi, sub); }
int size_Outer (void) { return (int)sizeof(struct Outer); }
int off_Outer_tag (void) { return (int)offsetof(struct Outer, tag); }
int off_Outer_i (void) { return (int)offsetof(struct Outer, i); }
int off_Outer_d (void) { return (int)offsetof(struct Outer, d); }
int off_Outer_a (void) { return (int)offsetof(struct Outer, a); }
int off_Outer_b (void) { return (int)offsetof(struct Outer, b); }


struct Pair pair_make (int a, int b) {
  struct Pair p;
  p.a = a;
  p.b = b;
  return p;
}

double int_double_sum (int a, double b) { return (double)a + b; }
double double_ret (void) { return 2.5; }
float scale_fi (float x, int n) { return x * (float)n; }
float int_float_scale (int n, float x) { return (float)n * x; }
double float_double_scale (float a, double b) { return (double)a * b; }
double double_float_scale (double a, float b) { return a * (double)b; }
double ddi_scale (double a, double b, int n) { return a * b * (double)n; }
double did_scale (double a, int n, double b) { return a * (double)n * b; }
double idd_scale (int n, double a, double b) { return (double)n * a * b; }

int pair_sum (struct Pair p) { return p.a + p.b; }

struct Pair pair_add (struct Pair p, struct Pair q) {
  struct Pair r;
  r.a = p.a + q.a;
  r.b = p.b + q.b;
  return r;
}

int pair_sum_ptr (struct Pair *p) { return p->a + p->b; }

void pair_bump (struct Pair *p, int d) {
  p->a += d;
  p->b += d;
}

int pair_array_sum (struct Pair *p, int n) {
  int sum = 0, i;
  for (i = 0; i < n; i++)
    sum += p[i].a + p[i].b;
  return sum;
}

struct PtrPair ptrpair_make (struct Pair *p, int tag) {
  struct PtrPair pp;
  pp.p = p;
  pp.tag = tag;
  return pp;
}

int ptrpair_sum (struct PtrPair pp) { return pp.p->a + pp.p->b + pp.tag; }

double big_sum (struct Big b) {
  return (double)b.c + b.d + (double)b.n;
}

struct Big big_make (char c, double d, long n) {
  struct Big b;
  b.c = c;
  b.d = d;
  b.n = n;
  return b;
}

struct Nested nested_make (int a, int b, int z) {
  struct Nested n;
  n.p.a = a;
  n.p.b = b;
  n.z = z;
  return n;
}

int nested_sum (struct Nested n) {
  return n.p.a + n.p.b + n.z;
}

int bits_sum (struct Bits b) {
  return (int)b.a + (int)b.b + (int)b.c;
}

int with_array_sum (struct WithArray w) {
  return w.a[0] + w.a[1] + w.a[2];
}

int with_union_sum (struct WithUnion w) {
  return w.t + w.u.i;
}

int val_int (union Val v) { return v.i; }

union Val val_make (int i) {
  union Val v;
  v.i = i;
  return v;
}

long long ll_add (long long a, long long b) { return a + b; }
unsigned long long ull_add (unsigned long long a, unsigned long long b) {
  return a + b;
}
double d_add (double a, double b) { return a + b; }
float f_add (float a, float b) { return a + b; }
int fn_apply (int (*fn)(int), int x) { return fn(x); }

int cmp_int (const void *a, const void *b) {
  int x = *(const int *)a;
  int y = *(const int *)b;
  return (x > y) - (x < y);
}

void sort_ints (int *arr, int n) {
  qsort(arr, (size_t)n, sizeof(int), cmp_int);
}

enum HelperColor { HC_RED = 1, HC_GREEN = 2, HC_BLUE = 3 };
enum HelperColor helper_color_next (enum HelperColor c) {
  return c == HC_BLUE ? HC_RED : (enum HelperColor)(c + 1);
}
int helper_color_value (enum HelperColor c) { return (int)c; }
_Bool helper_bool_not (_Bool b) { return !b; }

/* _Bool fields, including one-bit bitfields, for conversion tests. */
struct BoolBits { _Bool a : 1; _Bool b : 1; _Bool c; };
int size_BoolBits (void) { return (int)sizeof(struct BoolBits); }
int boolbits_get_a (struct BoolBits *p) { return (int)p->a; }
int boolbits_get_b (struct BoolBits *p) { return (int)p->b; }
int boolbits_get_c (struct BoolBits *p) { return (int)p->c; }
void boolbits_set_a (struct BoolBits *p, _Bool v) { p->a = v; }
void boolbits_set_b (struct BoolBits *p, _Bool v) { p->b = v; }
void boolbits_set_c (struct BoolBits *p, _Bool v) { p->c = v; }
int boolbits_by_value (struct BoolBits p) {
  return (int)p.a + (int)p.b + (int)p.c;
}

/* Variadic probes: check the vararg conversions without depending on a
** particular printf implementation. */
int vararg_first_is_null (int tag, ...) {
  va_list ap;
  void *p;
  (void)tag;
  va_start(ap, tag);
  p = va_arg(ap, void *);
  va_end(ap);
  return p == NULL;
}

long long vararg_fixed_sum (struct Pair p, enum HelperColor c, _Bool b,
                            long long n, ...) {
  va_list ap;
  long long x;
  va_start(ap, n);
  x = va_arg(ap, long long);
  va_end(ap);
  return (long long)p.a + p.b + (long long)c + (b ? 1 : 0) + n + x;
}
/* Callback with a struct-by-value argument. */
int call_pair_cb (int (*cb)(struct Pair), struct Pair p) {
  return cb(p);
}
/* Callback returning a struct by value. */
struct Pair call_pair_ret_cb (struct Pair (*cb)(void)) {
  return cb();
}
/* Thread-local storage through dlsym. */
__thread int ffi_tls_counter = 11;
int ffi_tls_get (void) { return ffi_tls_counter; }
void ffi_tls_set (int v) { ffi_tls_counter = v; }
/* Bitfield layout and access probes. */
struct BitPack { unsigned int a : 3; int b : 5; unsigned int c : 8; int d; };
int size_BitPack (void) { return (int)sizeof(struct BitPack); }
int off_BitPack_d (void) { return (int)offsetof(struct BitPack, d); }
int bitpack_a_ptr (const struct BitPack *p) { return (int)p->a; }
int bitpack_b_ptr (const struct BitPack *p) { return (int)p->b; }
int bitpack_c_ptr (const struct BitPack *p) { return (int)p->c; }
int bitpack_d_ptr (const struct BitPack *p) { return p->d; }
int bitpack_by_value (struct BitPack p) { return (int)p.a; }
struct BitMix { unsigned char a : 4; unsigned int b : 12;
                unsigned char c : 4; int d; };
int size_BitMix (void) { return (int)sizeof(struct BitMix); }
int off_BitMix_d (void) { return (int)offsetof(struct BitMix, d); }
int bitmix_a_ptr (const struct BitMix *p) { return (int)p->a; }
int bitmix_b_ptr (const struct BitMix *p) { return (int)p->b; }
int bitmix_c_ptr (const struct BitMix *p) { return (int)p->c; }
/* Structs with array members, passed and returned by value. */
struct Named { char name[8]; int n; };
int named_sum (struct Named x) {
  int i = 0;
  while (i < 8 && x.name[i] != '\0') i++;
  return i + x.n;
}
struct Named named_make (const char *s, int n) {
  struct Named x;
  int i;
  for (i = 0; i < 7 && s[i] != '\0'; i++) x.name[i] = s[i];
  x.name[i] = '\0';
  x.n = n;
  return x;
}
struct PairBox { struct Named items[2]; };
int box_sum (struct PairBox b) { return b.items[0].n + b.items[1].n; }
/* Scalar unions by value. */
union DoubleU { double d; };
double du_get (union DoubleU u) { return u.d; }
union DoubleU du_make (double d) { union DoubleU u; u.d = d; return u; }
union FloatU { float f; };
float fu_get (union FloatU u) { return u.f; }
union FloatU fu_make (float f) { union FloatU u; u.f = f; return u; }
union MixedU { float f; int i; };
int mu_get (union MixedU u) { return u.i; }
union MixedU mu_make (int i) { union MixedU u; u.i = i; return u; }
/* Callback returning a small union by value. */
int call_val_cb (union Val (*cb)(void)) { union Val v = cb(); return v.i; }
struct BitAfter { char x; int a : 3; };
int size_BitAfter (void) { return (int)sizeof(struct BitAfter); }
int bafter_a_ptr (const struct BitAfter *p) { return p->a; }
struct BitLong { char a : 4; long b : 40; char c; };
int size_BitLong (void) { return (int)sizeof(struct BitLong); }
int off_BitLong_c (void) { return (int)offsetof(struct BitLong, c); }
long blong_b_ptr (const struct BitLong *p) { return p->b; }
struct ZeroBit { char a; int : 0; char b; };
int size_ZeroBit (void) { return (int)sizeof(struct ZeroBit); }
int off_ZeroBit_b (void) { return (int)offsetof(struct ZeroBit, b); }
struct PadBit { unsigned a : 3; unsigned : 2; unsigned b : 3; };
int size_PadBit (void) { return (int)sizeof(struct PadBit); }
unsigned padbit_a_ptr (const struct PadBit *p) { return p->a; }
unsigned padbit_b_ptr (const struct PadBit *p) { return p->b; }
/* Packed union bitfields use only the bytes the bits occupy. */
union __attribute__((packed)) PackedBitU {
  unsigned char a : 3;
  unsigned int b : 17;
};
int size_PackedBitU (void) { return (int)sizeof(union PackedBitU); }
int align_PackedBitU (void) { return (int)_Alignof(union PackedBitU); }
unsigned packedbitu_b_ptr (const union PackedBitU *p) { return p->b; }
union __attribute__((packed)) PackedBitWide {
  unsigned long long a : 40;
  unsigned char c;
};
int size_PackedBitWide (void) { return (int)sizeof(union PackedBitWide); }
int align_PackedBitWide (void) { return (int)_Alignof(union PackedBitWide); }
unsigned long long packedbitwide_a_ptr (const union PackedBitWide *p) {
  return p->a;
}
union PairU { double d[2]; };
double pairu_sum (union PairU u) { return u.d[0] + u.d[1]; }
union PairU pairu_make (double a, double b) { union PairU u; u.d[0] = a; u.d[1] = b; return u; }
union LongPairU { long v[2]; };
long lpair_sum (union LongPairU u) { return u.v[0] + u.v[1]; }
union LongPairU lpair_make (long a, long b) { union LongPairU u; u.v[0] = a; u.v[1] = b; return u; }
struct PairUBox { int tag; union PairU u; };
double pairu_box_sum (struct PairUBox b) { return b.tag + b.u.d[0] + b.u.d[1]; }
union Mixed16 { struct { long l; double d; } s; double d[2]; };
double mixed16_get (union Mixed16 u) { return (double)u.s.l + u.s.d; }
union Mixed16 mixed16_make (long l, double d) {
  union Mixed16 u; u.s.l = l; u.s.d = d; return u;
}
struct Mixed16Box { int tag; union Mixed16 u; };
double mixed16_box_get (struct Mixed16Box b) { return b.tag + b.u.s.l + b.u.s.d; }
union BigD { double d[4]; };
double bigd_sum (union BigD u) { return u.d[0] + u.d[1] + u.d[2] + u.d[3]; }
union BigD bigd_make (double a, double b, double c, double d) {
  union BigD u; u.d[0]=a; u.d[1]=b; u.d[2]=c; u.d[3]=d; return u;
}
union Big3D { double d[3]; };
double big3d_sum (union Big3D u) { return u.d[0] + u.d[1] + u.d[2]; }
union BigL { long v[4]; };
long bigl_sum (union BigL u) { return u.v[0] + u.v[1] + u.v[2] + u.v[3]; }
struct BigDBox { int tag; union BigD u; };
double bigd_box_sum (struct BigDBox b) {
  return b.tag + b.u.d[0] + b.u.d[1] + b.u.d[2] + b.u.d[3];
}
union Char32 { char c[32]; };
int char32_sum (union Char32 u) { int i, s = 0; for (i = 0; i < 32; i++) s += u.c[i]; return s; }
union Odd9 { char c[9]; };
int odd9_sum (union Odd9 u) { int i, s = 0; for (i = 0; i < 9; i++) s += u.c[i]; return s; }
union Odd10 { short s[5]; };
int odd10_sum (union Odd10 u) { int i, s = 0; for (i = 0; i < 5; i++) s += u.s[i]; return s; }
union Odd12 { float f[3]; };
float odd12_sum (union Odd12 u) { return u.f[0] + u.f[1] + u.f[2]; }
union Odd12 odd12_make (float a, float b, float c) {
  union Odd12 u; u.f[0]=a; u.f[1]=b; u.f[2]=c; return u;
}
union Odd12I { int v[3]; };
int odd12i_sum (union Odd12I u) { return u.v[0] + u.v[1] + u.v[2]; }
struct Odd12Box { int tag; union Odd12 u; };
float odd12_box_sum (struct Odd12Box b) { return b.tag + b.u.f[0] + b.u.f[1] + b.u.f[2]; }
union BitU { unsigned a:3; unsigned b:5; };
unsigned bitu_b (union BitU u) { return u.b; }
struct BitBY { unsigned a:3; unsigned b:5; int c; };
int bitby_sum (struct BitBY s) { return (int)s.a + (int)s.b + s.c; }
struct BitBY bitby_make (unsigned a, unsigned b, int c) {
  struct BitBY s; s.a = a; s.b = b; s.c = c; return s;
}
struct BitPacked { unsigned a:3; unsigned b:5; unsigned c:3; };
int bitpacked_sum (struct BitPacked s) { return (int)s.a + (int)s.b + (int)s.c; }
struct __attribute__((packed)) PackedS { char c; int i; short s; };
int size_PackedS (void) { return (int)sizeof(struct PackedS); }
int off_PackedS_i (void) { return (int)offsetof(struct PackedS, i); }
int off_PackedS_s (void) { return (int)offsetof(struct PackedS, s); }
int packed_i_ptr (const struct PackedS *p) { return p->i; }
int packed_by_value (struct PackedS p) { return p.i; }
#pragma pack(push, 1)
struct PragmaPacked { char c; int i; short s; };
#pragma pack(pop)
int size_PragmaPacked (void) { return (int)sizeof(struct PragmaPacked); }
int off_PragmaPacked_i (void) { return (int)offsetof(struct PragmaPacked, i); }
int pragmapacked_i_ptr (const struct PragmaPacked *p) { return p->i; }
#pragma pack(push, 2)
struct Pack2 { char c; int i; };
#pragma pack(pop)
int size_Pack2 (void) { return (int)sizeof(struct Pack2); }
int off_Pack2_i (void) { return (int)offsetof(struct Pack2, i); }
struct __attribute__((aligned(16))) AlignedS { int x; };
int size_AlignedS (void) { return (int)sizeof(struct AlignedS); }
int align_AlignedS (void) { return (int)_Alignof(struct AlignedS); }
struct __attribute__((packed, aligned(2))) PackAligned { char c; int i; };
int size_PackAligned (void) { return (int)sizeof(struct PackAligned); }
int align_PackAligned (void) { return (int)_Alignof(struct PackAligned); }
int cb_int (int (*cb)(int), int n) { return cb ? cb(n) : -1; }
struct SzA { char c; int i; };
struct SzB { char c[sizeof(struct SzA)]; int tail; };
enum { SZ_ENUM = (int)sizeof(struct SzA) };
int size_SzB (void) { return (int)sizeof(struct SzB); }
int size_SzArr (void) { return (int)sizeof(int[4]); }
struct OffA { char c; int i; };
int off_OffA_i (void) { return (int)offsetof(struct OffA, i); }
int align_OffA (void) { return (int)_Alignof(struct OffA); }
union BigCharU { char c[8192]; };
int bigchar_sum (union BigCharU u) {
  int i, s = 0;
  for (i = 0; i < 8192; i++) s += (unsigned char)u.c[i];
  return s;
}
union Big600 { char c[600000]; };
int big600_sum (union Big600 u) {
  int i, s = 0;
  for (i = 0; i < 600000; i++) s += (unsigned char)u.c[i];
  return s;
}
struct __attribute__((packed)) PackedWide { int a; long b; char c; };
long packedwide_sum (struct PackedWide p) { return p.a + p.b + p.c; }
struct PackedS packedmake (int i) { struct PackedS p; p.c=1; p.i=i; p.s=2; return p; }
struct PackedS packedmake0 (void) { struct PackedS p; p.c=5; p.i=777; p.s=9; return p; }
struct PackedS packedmakef (double d) { struct PackedS p; p.c=2; p.i=(int)d; p.s=3; return p; }
struct PackedS packedmake2 (int a, int b) { struct PackedS p; p.c=(char)a; p.i=a+b; p.s=(short)b; return p; }
struct PackedS packedmake3 (int a, double b, int c) { struct PackedS p; p.c=(char)a; p.i=a+(int)b+c; p.s=(short)c; return p; }
struct PackedS packedswap (struct PackedS p) { struct PackedS q; q.c=p.s; q.i=p.i+1; q.s=p.c; return q; }
struct PackedS packedadd (struct PackedS a, struct PackedS b) {
  struct PackedS q;
  q.c = (char)(a.c + b.c);
  q.i = a.i + b.i;
  q.s = (short)(a.s + b.s);
  return q;
}
struct PackedS packedwideadd (struct PackedWide a, struct PackedWide b) {
  struct PackedS q;
  q.c = (char)(a.c + b.c);
  q.i = (int)(a.a + b.a);
  q.s = (short)(a.b + b.b);
  return q;
}
struct PackedWide packedwideid (struct PackedWide p) { return p; }
struct PackedS packedmix (struct PackedS p, int k) { struct PackedS q; q.c=p.c; q.i=p.i+k; q.s=p.s; return q; }
struct PackedS packedmixf (struct PackedS p, double d) { struct PackedS q; q.c=p.c; q.i=p.i+(int)d; q.s=p.s; return q; }
struct PackedS packedmix2 (struct PackedS p, int a, double b) { struct PackedS q; q.c=p.c; q.i=p.i+a+(int)b; q.s=p.s; return q; }
struct PackedS packedmixmulti (struct PackedS a, struct PackedS b, int k) {
  struct PackedS q; q.c=(char)(a.c+b.c); q.i=a.i+b.i+k; q.s=(short)(a.s+b.s); return q;
}
struct PackedS packedmixmulti2 (struct PackedS a, double d, struct PackedS b, int k) {
  struct PackedS q; q.c=(char)(a.c+b.c); q.i=a.i+b.i+k+(int)d; q.s=(short)(a.s+b.s); return q;
}
struct PackedS packedadd4 (struct PackedS a, struct PackedS b, struct PackedS c, struct PackedS d) {
  struct PackedS q; q.c=(char)(a.c+b.c+c.c+d.c); q.i=a.i+b.i+c.i+d.i; q.s=(short)(a.s+b.s+c.s+d.s); return q;
}
typedef int (*packed_cb_t)(struct PackedS);
typedef struct PackedS (*packed_ret_cb_t)(struct PackedS);
typedef struct PackedWide (*wide_ret_cb_t)(struct PackedWide);
static packed_cb_t g_packed_cb;
static packed_ret_cb_t g_packed_ret_cb;
static wide_ret_cb_t g_wide_ret_cb;
void set_packed_cb (packed_cb_t cb) { g_packed_cb = cb; }
void set_packed_ret_cb (packed_ret_cb_t cb) { g_packed_ret_cb = cb; }
void set_wide_ret_cb (wide_ret_cb_t cb) { g_wide_ret_cb = cb; }
int invoke_packed (struct PackedS p) { return g_packed_cb(p); }
struct PackedS invoke_packed_ret (struct PackedS p) { return g_packed_ret_cb(p); }
struct PackedWide invoke_wide (struct PackedWide p) { return g_wide_ret_cb(p); }
typedef double (*double_cb_t)(struct PackedS);
static double_cb_t g_double_cb;
void set_double_cb (double_cb_t cb) { g_double_cb = cb; }
double invoke_packed_d (struct PackedS p) { return g_double_cb(p); }
typedef int (*packed2_cb_t)(struct PackedS, struct PackedS);
static packed2_cb_t g_packed2_cb;
void set_packed2_cb (packed2_cb_t cb) { g_packed2_cb = cb; }
int invoke_stored2 (void) {
  struct PackedS a = {1, 100, 2};
  struct PackedS b = {3, 20, 4};
  return g_packed2_cb(a, b);
}
typedef struct PackedS (*packed2_ret_cb_t)(struct PackedS, struct PackedS);
static packed2_ret_cb_t g_packed2_ret_cb;
void set_packed2_ret_cb (packed2_ret_cb_t cb) { g_packed2_ret_cb = cb; }
struct PackedS invoke_stored2_ret (void) {
  struct PackedS a = {1, 100, 2};
  struct PackedS b = {3, 20, 4};
  return g_packed2_ret_cb(a, b);
}
typedef int (*mix_cb_t)(struct PackedS, int);
static mix_cb_t g_mix_cb;
void set_mix_cb (mix_cb_t cb) { g_mix_cb = cb; }
int invoke_stored_mix (void) { struct PackedS p = {1, 100, 2}; return g_mix_cb(p, 1000); }
typedef struct PackedS (*mix_ret_cb_t)(struct PackedS, int);
static mix_ret_cb_t g_mix_ret_cb;
void set_mix_ret_cb (mix_ret_cb_t cb) { g_mix_ret_cb = cb; }
struct PackedS invoke_stored_mix_ret (void) { struct PackedS p = {1, 100, 2}; return g_mix_ret_cb(p, 1000); }
typedef int (*mix2_cb_t)(struct PackedS, struct PackedS, int);
static mix2_cb_t g_mix2_cb;
void set_mix2_cb (mix2_cb_t cb) { g_mix2_cb = cb; }
int invoke_stored_mix2 (void) { struct PackedS a={1,100,2}, b={3,20,4}; return g_mix2_cb(a,b,1000); }
typedef int (*mixf_cb_t)(struct PackedS, double);
static mixf_cb_t g_mixf_cb;
void set_mixf_cb (mixf_cb_t cb) { g_mixf_cb = cb; }
int invoke_stored_mixf (void) { struct PackedS p={1,100,2}; return g_mixf_cb(p, 2.5); }

/* Zero-width bitfield alignment inside packed structs.  GCC/Clang still
** start the following field on the base type's natural boundary. */
struct ZWInner { int x; char y; };
struct ZWPack1 {
  void *p;
  unsigned char a : 1;
  unsigned char b : 2;
  short c;
  short : 0;
} __attribute__((packed));
struct ZWPack2 {
  short a : 4;
  long long : 0;
  unsigned char b : 3;
  struct ZWInner inner;
  char c;
} __attribute__((packed));
#pragma pack(push, 1)
struct ZWPack3 {
  short a : 4;
  long long : 0;
  unsigned char b : 3;
  char c;
};
#pragma pack(pop)
struct ZWPack4 {
  struct ZWInner s;
  char a : 1;
  unsigned int : 0;
  unsigned long long b : 9;
  struct ZWInner t;
} __attribute__((packed));
struct ZWPack5 { char a; long long : 0; char b; } __attribute__((packed));
struct ZWPack6 { char a; long long : 0; char b; };
struct ZWPack7 { char a; short : 0; } __attribute__((packed, aligned(16)));

int size_ZWPack1 (void) { return (int)sizeof(struct ZWPack1); }
int align_ZWPack1 (void) { return (int)_Alignof(struct ZWPack1); }
int off_ZWPack1_c (void) { return (int)offsetof(struct ZWPack1, c); }
int size_ZWPack2 (void) { return (int)sizeof(struct ZWPack2); }
int off_ZWPack2_inner (void) { return (int)offsetof(struct ZWPack2, inner); }
int off_ZWPack2_c (void) { return (int)offsetof(struct ZWPack2, c); }
int size_ZWPack3 (void) { return (int)sizeof(struct ZWPack3); }
int off_ZWPack3_c (void) { return (int)offsetof(struct ZWPack3, c); }
int size_ZWPack4 (void) { return (int)sizeof(struct ZWPack4); }
int off_ZWPack4_t (void) { return (int)offsetof(struct ZWPack4, t); }
int size_ZWPack5 (void) { return (int)sizeof(struct ZWPack5); }
int off_ZWPack5_b (void) { return (int)offsetof(struct ZWPack5, b); }
int size_ZWPack6 (void) { return (int)sizeof(struct ZWPack6); }
int off_ZWPack6_b (void) { return (int)offsetof(struct ZWPack6, b); }
int size_ZWPack7 (void) { return (int)sizeof(struct ZWPack7); }
int align_ZWPack7 (void) { return (int)_Alignof(struct ZWPack7); }

/* #pragma pack(n) packs consecutive bitfields without retiring to the
** base type's storage unit, while non-bitfield members still use the
** reduced alignment. */
#pragma pack(push, 2)
struct PPack2A {
  unsigned short f0 : 6;
  unsigned short f1 : 15;
  signed char f2 : 7;
};
struct PPack2B {
  unsigned int f0 : 21;
  long long f1;
  unsigned short f2 : 13;
  short f3 : 14;
  unsigned char f4 : 4;
};
union PPack2U { unsigned long long : 0; long long f1 : 23; unsigned char f2 : 4; };
#pragma pack(pop)
#pragma pack(push, 8)
struct PPack8A { char a; unsigned int b : 31; unsigned int c : 31; char d; };
struct PPack8B {
  unsigned short f0 : 6;
  unsigned short f1 : 15;
  signed char f2 : 7;
};
#pragma pack(pop)

int size_PPack2A (void) { return (int)sizeof(struct PPack2A); }
int align_PPack2A (void) { return (int)_Alignof(struct PPack2A); }
int size_PPack2B (void) { return (int)sizeof(struct PPack2B); }
int align_PPack2B (void) { return (int)_Alignof(struct PPack2B); }
int size_PPack2U (void) { return (int)sizeof(union PPack2U); }
int align_PPack2U (void) { return (int)_Alignof(union PPack2U); }
int size_PPack8A (void) { return (int)sizeof(struct PPack8A); }
int size_PPack8B (void) { return (int)sizeof(struct PPack8B); }

/* A 64-bit bitfield that starts at bit 1 spans nine bytes; the accessors
** must read and write it without touching bytes outside the struct. */
struct WideBit {
  unsigned char a : 1;
  unsigned long long b : 64;
} __attribute__((packed));
struct WideBitS {
  unsigned char a : 1;
  long long b : 64;
} __attribute__((packed));
struct WideBit3 {
  unsigned char a : 7;
  unsigned long long b : 64;
  unsigned char c;
} __attribute__((packed));

int size_WideBit (void) { return (int)sizeof(struct WideBit); }
int align_WideBit (void) { return (int)_Alignof(struct WideBit); }
int size_WideBitS (void) { return (int)sizeof(struct WideBitS); }
int size_WideBit3 (void) { return (int)sizeof(struct WideBit3); }
int off_WideBit3_c (void) { return (int)offsetof(struct WideBit3, c); }
unsigned long long widebit_b (struct WideBit *p) { return p->b; }
void widebit_set_b (struct WideBit *p, unsigned long long v) { p->b = v; }
long long widebits_b (struct WideBitS *p) { return p->b; }
int widebit3_c (struct WideBit3 *p) { return p->c; }

/* Scalar zero-argument returns used by the J4 call-width tests. */
float trace_float_ret (void) { return 1.25f; }
double trace_double_ret (void) { return 2.5; }
signed char trace_schar_ret (void) { return -5; }
unsigned int trace_uint_ret (void) { return 0xffffffffu; }

/* Packed aggregates by value.  The cdef must use the same pack pragma. */
#pragma pack(push, 1)
typedef struct { char c; int i; } packed_pair_t;
typedef struct { char a; short b; int c; } packed_triple_t;
typedef struct { char c; double d; } packed_mixed_t;
#pragma pack(pop)

packed_pair_t helper_packed_pair_add (packed_pair_t p, int k) {
  p.c = (char)(p.c + k);
  p.i += k;
  return p;
}

packed_triple_t helper_packed_triple_add (packed_triple_t p, int k) {
  p.a = (char)(p.a + k);
  p.b = (short)(p.b + k);
  p.c += k;
  return p;
}

packed_mixed_t helper_packed_mixed_shift (packed_mixed_t p, double k) {
  p.c = (char)(p.c + 1);
  p.d += k;
  return p;
}

enum HelperNeg { HELPER_NEG = -1, HELPER_POS = 7 };

enum HelperNeg helper_neg_enum (enum HelperNeg e) {
  return (enum HelperNeg)((int)e - 2);
}

/* Fixed-arity calls at the stack-array argument boundary. */
int helper_sum8 (int a, int b, int c, int d, int e, int f, int g, int h) {
  return a + b + c + d + e + f + g + h;
}

int helper_sum9 (int a, int b, int c, int d, int e, int f, int g, int h,
                 int i) {
  return a + b + c + d + e + f + g + h + i;
}

double helper_sum8d (double a, double b, double c, double d, double e,
                     double f, double g, double h) {
  return a + b + c + d + e + f + g + h;
}

double helper_mix8 (int a, double b, int c, double d, const char *s, int e,
                    double f, int g) {
  return (double)a + b + (double)c + d + (double)strlen(s)
         + (double)e + f + (double)g;
}

double helper_mix9 (int a, double b, int c, double d, const char *s, int e,
                    double f, int g, const char *t) {
  return (double)a + b + (double)c + d + (double)strlen(s)
         + (double)e + f + (double)g + (double)strlen(t);
}

int helper_errno8 (int err, int a, int b, int c, int d, int e, int f, int g) {
  errno = err;
  return a + b + c + d + e + f + g;
}

int helper_errno9 (int err, int a, int b, int c, int d, int e, int f, int g,
                   int h) {
  errno = err;
  return a + b + c + d + e + f + g + h;
}

int helper_zero (void) { return 42; }

int helper_sum16 (int a, int b, int c, int d, int e, int f, int g, int h,
                  int i, int j, int k, int l, int m, int n, int o, int p) {
  return a + b + c + d + e + f + g + h + i + j + k + l + m + n + o + p;
}

struct FfiPairHeap { int a; int b; };

struct FfiPairHeap helper_pair9 (int a, int b, int c, int d, int e, int f,
                                 int g, int h, int i) {
  struct FfiPairHeap p = { a + i, b + h + c + d + e + f + g };
  return p;
}

struct FfiPairHeap helper_pair16 (int a, int b, int c, int d, int e, int f, int g,
                           int h, int i, int j, int k, int l, int m, int n,
                           int o, int p) {
  struct FfiPairHeap r = { a + p,
    b + c + d + e + f + g + h + i + j + k + l + m + n + o };
  return r;
}

struct FfiPairHeap8 { int a; int b; };

struct FfiPairHeap8 helper_pair8 (int a, int b, int c, int d, int e, int f,
                                  int g, int h) {
  struct FfiPairHeap8 p = { a + h, b + c + d + e + f + g };
  return p;
}

double helper_mix16 (int a, double b, int c, double d, const char *s, int e,
                     double f, int g, const char *t, int h, double i, int j,
                     const char *u, int k, double l, int m) {
  return (double)a + b + (double)c + d + (double)strlen(s)
         + (double)e + f + (double)g + (double)strlen(t)
         + (double)h + i + (double)j + (double)strlen(u)
         + (double)k + l + (double)m;
}

int helper_isnull (const char *s) { return s == NULL; }

int helper_isnull9 (const char *s, int a, int b, int c, int d, int e, int f,
                    int g, int h) {
  return (s == NULL) + a + b + c + d + e + f + g + h;
}

int helper_errno16 (int err, int a, int b, int c, int d, int e, int f, int g,
                    int h, int i, int j, int k, int l, int m, int n, int o,
                    int p) {
  errno = err;
  return a + b + c + d + e + f + g + h + i + j + k + l + m + n + o + p;
}

/* Extern globals for the data-symbol unit test. */
int test_global_int = 42;
double test_global_double = 2.5;
char test_global_name[16] = "luar";
int test_global_values[4] = { 10, 20, 30, 40 };
int test_global_read_int (void) { return test_global_int; }
void test_global_set_int (int v) { test_global_int = v; }
int test_global_read_value (int i) { return test_global_values[i]; }
int *test_global_int_ptr (void) { return &test_global_int; }
int *test_global_values_ptr (void) { return test_global_values; }

const int helper_const_value = 77;

const int helper_const_a = 11;
const int helper_const_b = 22;
const int helper_const_c = 33;
const int helper_const_d = 44;

const unsigned int helper_const_u = 4000000000u;
const long helper_const_l = -5;
const double helper_const_f = 1.5;

int helper_var_value = 1;
int helper_var_other = 2;
void helper_set_vars (int a, int b) {
  helper_var_value = a;
  helper_var_other = b;
}

int helper_array[3] = { 1, 2, 3 };
struct Pair helper_pair_global = { 4, 5 };
int *helper_ptr_global = &helper_array[1];
int helper_array_get (int i) { return helper_array[i]; }
void helper_array_set (int i, int v) { helper_array[i] = v; }

int helper_sum4_538 (int a, int b, int c, int d) { return a + b + c + d; }

int helper_sum4_539 (int a, int b, int c, int d) { return a + b + c + d; }

int helper_sum4_540 (int a, int b, int c, int d) { return a + b + c + d; }

int helper_global_542 = 42;
void helper_set_global_542 (int v) { helper_global_542 = v; }

static int (*helper_saved_cb) (int);
void helper_set_cb (int (*f) (int)) { helper_saved_cb = f; }
int helper_call_cb (int x) { return helper_saved_cb(x); }

struct F573P { char c; int i; } __attribute__((packed));
static int (*helper_cb573) (struct F573P, struct F573P, int);
void helper_set_cb573 (int (*cb) (struct F573P, struct F573P, int)) {
  helper_cb573 = cb;
}
int helper_call_cb573 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb573(a, b, 5);
}

int helper_cb_errno (int (*cb) (int)) {
  errno = 0;
  cb(1);
  return errno;
}

struct F618P { char c; int i; } __attribute__((packed));
int helper_cb_errno618 (int (*cb) (struct F618P)) {
  struct F618P p = { 1, 2 };
  errno = 0;
  cb(p);
  return errno;
}

struct F619P { char c; int i; } __attribute__((packed));
struct F619P helper_cb_errno619 (struct F619P (*cb) (struct F619P)) {
  struct F619P p = { 1, 2 };
  errno = 0;
  return cb(p);
}

struct F620P { char c; int i; } __attribute__((packed));
int helper_cb_errno620 (int (*cb) (struct F620P, int)) {
  struct F620P p = { 3, 4 };
  errno = 0;
  cb(p, 2);
  return errno;
}

struct F621P { char c; int i; } __attribute__((packed));
struct F621P helper_cb_errno621 (struct F621P (*cb) (int, struct F621P)) {
  struct F621P p = { 5, 6 };
  errno = 0;
  return cb(2, p);
}

int (*helper_null_fn (void)) (int) { return NULL; }

int helper_is_null_fn (int (*f) (int)) { return f == NULL; }

int helper_is_null_fn_vararg (int n, ...) {
  va_list ap;
  int (*f) (int);
  (void)n;
  va_start(ap, n);
  f = va_arg(ap, int (*) (int));
  va_end(ap);
  return f == NULL;
}

int (*helper_id_fn (int (*f) (int))) (int) { return f; }

static double (*helper_cb_j380) (struct F573P, struct F573P, int);
void helper_set_cb_j380 (double (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j380 = cb;
}
double helper_call_cb_j380 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j380(a, b, 5);
}

typedef int (*helper_fn_j381) (int);
static helper_fn_j381 (*helper_cb_j381) (struct F573P, struct F573P, int);
void helper_set_cb_j381 (helper_fn_j381 (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j381 = cb;
}
int helper_call_cb_j381 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  helper_fn_j381 p = helper_cb_j381(a, b, 5);
  return p != NULL ? p(-6) : -1;
}

static const char * (*helper_cb_j382) (struct F573P, struct F573P, int);
void helper_set_cb_j382 (const char * (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j382 = cb;
}
int helper_call_cb_j382 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  const char *s = helper_cb_j382(a, b, 5);
  return s != NULL && strcmp(s, "abc") == 0;
}

static int * (*helper_cb_j383) (struct F573P, struct F573P, int);
void helper_set_cb_j383 (int * (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j383 = cb;
}
int helper_call_cb_j383 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  int *p = helper_cb_j383(a, b, 5);
  return p != NULL ? p[0] : -1;
}

static int (*helper_cb_j384) (struct F573P, struct F573P, int);
void helper_set_cb_j384 (int (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j384 = cb;
}
int helper_call_cb_j384 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j384(a, b, 5);
}

static int (*helper_cb_j385) (struct F573P, struct F573P, int);
void helper_set_cb_j385 (int (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j385 = cb;
}
int helper_call_cb_j385 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j385(a, b, 5);
}

static float (*helper_cb_j386) (struct F573P, struct F573P, int);
void helper_set_cb_j386 (float (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j386 = cb;
}
float helper_call_cb_j386 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j386(a, b, 5);
}

static long long (*helper_cb_j387) (struct F573P, struct F573P, int);
void helper_set_cb_j387 (long long (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j387 = cb;
}
long long helper_call_cb_j387 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j387(a, b, 5);
}

static unsigned long long (*helper_cb_j388) (struct F573P, struct F573P, int);
void helper_set_cb_j388 (unsigned long long (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j388 = cb;
}
unsigned long long helper_call_cb_j388 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j388(a, b, 5);
}

static signed char (*helper_cb_j389) (struct F573P, struct F573P, int);
void helper_set_cb_j389 (signed char (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j389 = cb;
}
signed char helper_call_cb_j389 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j389(a, b, 5);
}

static unsigned char (*helper_cb_j390) (struct F573P, struct F573P, int);
void helper_set_cb_j390 (unsigned char (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j390 = cb;
}
unsigned char helper_call_cb_j390 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j390(a, b, 5);
}

static short (*helper_cb_j391) (struct F573P, struct F573P, int);
void helper_set_cb_j391 (short (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j391 = cb;
}
short helper_call_cb_j391 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j391(a, b, 5);
}

static unsigned short (*helper_cb_j392) (struct F573P, struct F573P, int);
void helper_set_cb_j392 (unsigned short (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j392 = cb;
}
unsigned short helper_call_cb_j392 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j392(a, b, 5);
}

static int (*helper_cb_j393) (struct F573P, struct F573P, int);
void helper_set_cb_j393 (int (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j393 = cb;
}
int helper_call_cb_j393 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j393(a, b, 5);
}

static unsigned int (*helper_cb_j394) (struct F573P, struct F573P, int);
void helper_set_cb_j394 (unsigned int (*cb) (struct F573P, struct F573P, int)) {
  helper_cb_j394 = cb;
}
unsigned int helper_call_cb_j394 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return helper_cb_j394(a, b, 5);
}

int helper_cb_j395 (int (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j396 (double (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j397 (int (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j398 (int (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j399 (float (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j400 (const char * (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j401 (int (*(*cb) (struct F573P, struct F573P, int)) (int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j402 (int * (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j403 (long long (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j404 (unsigned long long (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j405 (void (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(a, b, 5);
  return errno;
}

int helper_cb_j406 (void (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j407 (void (*cb) (int, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  errno = 0;
  cb(9, a, b);
  return errno;
}

static int * (*helper_cb_j408) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j408 (int * (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j408 = cb;
}
int helper_call_cb_j408 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  int *p = helper_cb_j408(a, b, c);
  return p != NULL ? p[0] : -1;
}

static int (*helper_cb_j409) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j409 (int (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j409 = cb;
}
int helper_call_cb_j409 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j409(a, b, c);
}

static void (*helper_cb_j410) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j410 (void (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j410 = cb;
}
void helper_call_cb_j410 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  helper_cb_j410(a, b, c);
}

static void (*helper_cb_j411) (int, struct F573P, struct F573P);
void helper_set_cb_j411 (void (*cb) (int, struct F573P, struct F573P)) {
  helper_cb_j411 = cb;
}
void helper_call_cb_j411 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  helper_cb_j411(9, a, b);
}

static double (*helper_cb_j412) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j412 (double (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j412 = cb;
}
double helper_call_cb_j412 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j412(a, b, c);
}

static float (*helper_cb_j413) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j413 (float (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j413 = cb;
}
float helper_call_cb_j413 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j413(a, b, c);
}

static long long (*helper_cb_j414) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j414 (long long (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j414 = cb;
}
long long helper_call_cb_j414 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j414(a, b, c);
}

static unsigned long long (*helper_cb_j415) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j415 (unsigned long long (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j415 = cb;
}
unsigned long long helper_call_cb_j415 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j415(a, b, c);
}

typedef int (*helper_fn_j416) (int);
static helper_fn_j416 (*helper_cb_j416) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j416 (helper_fn_j416 (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j416 = cb;
}
int helper_call_cb_j416 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  helper_fn_j416 p = helper_cb_j416(a, b, c);
  return p != NULL ? p(-6) : -1;
}

static const char * (*helper_cb_j417) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j417 (const char * (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j417 = cb;
}
int helper_call_cb_j417 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  const char *s = helper_cb_j417(a, b, c);
  return s != NULL && strcmp(s, "abc") == 0;
}

static int (*helper_cb_j418) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j418 (int (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j418 = cb;
}
int helper_call_cb_j418 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j418(a, b, c);
}

static int (*helper_cb_j419) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j419 (int (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j419 = cb;
}
int helper_call_cb_j419 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j419(a, b, c);
}

static signed char (*helper_cb_j420) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j420 (signed char (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j420 = cb;
}
signed char helper_call_cb_j420 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j420(a, b, c);
}

static unsigned char (*helper_cb_j421) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j421 (unsigned char (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j421 = cb;
}
unsigned char helper_call_cb_j421 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j421(a, b, c);
}

static short (*helper_cb_j422) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j422 (short (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j422 = cb;
}
short helper_call_cb_j422 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j422(a, b, c);
}

static unsigned short (*helper_cb_j423) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j423 (unsigned short (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j423 = cb;
}
unsigned short helper_call_cb_j423 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j423(a, b, c);
}

static int (*helper_cb_j424) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j424 (int (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j424 = cb;
}
int helper_call_cb_j424 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j424(a, b, c);
}

static unsigned int (*helper_cb_j425) (struct F573P, struct F573P, struct F573P);
void helper_set_cb_j425 (unsigned int (*cb) (struct F573P, struct F573P, struct F573P)) {
  helper_cb_j425 = cb;
}
unsigned int helper_call_cb_j425 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j425(a, b, c);
}

int helper_cb_j426 (float (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j427 (double (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j428 (int (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j429 (_Bool (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j430 (long long (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j431 (unsigned long long (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j432 (const char * (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j433 (int (*(*cb) (struct F573P, struct F573P, struct F573P)) (int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j434 (int * (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j435 (signed char (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j436 (unsigned char (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j437 (short (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j438 (unsigned short (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j439 (int (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j440 (unsigned int (*cb) (struct F573P, struct F573P, struct F573P)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c);
  return errno;
}

int helper_cb_j441 (int (*cb) (struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return cb(a, b, 5);
}

int helper_cb_j442 (int (*cb) (int, int, int)) {
  return cb(1, 2, 3);
}

void helper_cb_j443 (void (*cb) (int)) {
  cb(1);
}

int helper_cb_j451 (int (*cb) (struct F573P, struct F573P, int), int k) {
  struct F573P a = { 1, 2 }, b = { 3, 4 };
  return cb(a, b, k);
}

static int (*helper_cb_j453) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j453 (int (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j453 = cb;
}
int helper_call_cb_j453 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j453(a, b, c, 7);
}

static double (*helper_cb_j454) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j454 (double (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j454 = cb;
}
double helper_call_cb_j454 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j454(a, b, c, 7);
}

static void (*helper_cb_j455) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j455 (void (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j455 = cb;
}
void helper_call_cb_j455 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  helper_cb_j455(a, b, c, 7);
}

static int * (*helper_cb_j456) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j456 (int * (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j456 = cb;
}
int helper_call_cb_j456 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  int *p = helper_cb_j456(a, b, c, 7);
  return p != NULL ? p[0] : -1;
}

static const char * (*helper_cb_j457) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j457 (const char * (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j457 = cb;
}
int helper_call_cb_j457 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  const char *s = helper_cb_j457(a, b, c, 7);
  return s != NULL && strcmp(s, "abc") == 0;
}

static int (*helper_cb_j458) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j458 (int (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j458 = cb;
}
int helper_call_cb_j458 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j458(a, b, c, 7);
}

static int (*helper_cb_j459) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j459 (int (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j459 = cb;
}
int helper_call_cb_j459 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j459(a, b, c, 7);
}

static long long (*helper_cb_j460) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j460 (long long (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j460 = cb;
}
long long helper_call_cb_j460 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j460(a, b, c, 7);
}

static unsigned long long (*helper_cb_j461) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j461 (unsigned long long (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j461 = cb;
}
unsigned long long helper_call_cb_j461 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j461(a, b, c, 7);
}

static signed char (*helper_cb_j462) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j462 (signed char (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j462 = cb;
}
signed char helper_call_cb_j462 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j462(a, b, c, 7);
}

static unsigned char (*helper_cb_j463) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j463 (unsigned char (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j463 = cb;
}
unsigned char helper_call_cb_j463 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j463(a, b, c, 7);
}

static short (*helper_cb_j464) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j464 (short (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j464 = cb;
}
short helper_call_cb_j464 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j464(a, b, c, 7);
}

static unsigned short (*helper_cb_j465) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j465 (unsigned short (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j465 = cb;
}
unsigned short helper_call_cb_j465 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j465(a, b, c, 7);
}

static int (*helper_cb_j466) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j466 (int (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j466 = cb;
}
int helper_call_cb_j466 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j466(a, b, c, 7);
}

static unsigned int (*helper_cb_j467) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j467 (unsigned int (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j467 = cb;
}
unsigned int helper_call_cb_j467 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j467(a, b, c, 7);
}

static float (*helper_cb_j468) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j468 (float (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j468 = cb;
}
float helper_call_cb_j468 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  return helper_cb_j468(a, b, c, 7);
}

typedef int (*helper_fn_j469) (int);
static helper_fn_j469 (*helper_cb_j469) (struct F573P, struct F573P, struct F573P, int);
void helper_set_cb_j469 (helper_fn_j469 (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  helper_cb_j469 = cb;
}
int helper_call_cb_j469 (void) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  helper_fn_j469 p = helper_cb_j469(a, b, c, 7);
  return p != NULL ? p(-6) : -1;
}

int helper_cb_j470 (int (*cb) (struct F573P, struct F573P, struct F573P, int)) {
  struct F573P a = { 1, 2 }, b = { 3, 4 }, c = { 5, 6 };
  errno = 0;
  cb(a, b, c, 7);
  return errno;
}

union J480U { double d; char c; } __attribute__((packed));
static int (*helper_cb_j480) (union J480U);
void helper_set_cb_j480 (int (*cb) (union J480U)) {
  helper_cb_j480 = cb;
}
int helper_call_cb_j480 (double d) {
  union J480U u;
  u.d = d;
  return helper_cb_j480(u);
}

union J481U { double d; char c; } __attribute__((packed));
static union J481U (*helper_cb_j481) (void);
void helper_set_cb_j481 (union J481U (*cb) (void)) {
  helper_cb_j481 = cb;
}
double helper_call_cb_j481 (void) {
  union J481U u = helper_cb_j481();
  return u.d;
}

struct J487P16 { long long a; long long b; } __attribute__((packed));
static long long (*helper_cb_j487) (struct J487P16);
void helper_set_cb_j487 (long long (*cb) (struct J487P16)) {
  helper_cb_j487 = cb;
}
long long helper_call_cb_j487 (void) {
  struct J487P16 p = { 40, 2 };
  return helper_cb_j487(p);
}

struct J489P8 { int a; int b; } __attribute__((packed));
static int (*helper_cb_j489) (int, struct J489P8);
void helper_set_cb_j489 (int (*cb) (int, struct J489P8)) {
  helper_cb_j489 = cb;
}
int helper_call_cb_j489 (void) {
  struct J489P8 p = { 40, 2 };
  return helper_cb_j489(5, p);
}

struct J490P16 { long long a; long long b; } __attribute__((packed));
static struct J490P16 (*helper_cb_j490) (void);
void helper_set_cb_j490 (struct J490P16 (*cb) (void)) {
  helper_cb_j490 = cb;
}
long long helper_call_cb_j490 (void) {
  struct J490P16 p = helper_cb_j490();
  return p.a + p.b;
}

struct J491P8 { int a; int b; } __attribute__((packed));
int helper_j491_call (int k, struct J491P8 p) {
  return k + p.a + p.b;
}
int helper_j491_two (int k, struct J491P8 p, struct J491P8 q) {
  return k + p.a + p.b + q.a + q.b;
}
struct J491P8 helper_j491_make (int k) {
  struct J491P8 p = { k + 1, k + 2 };
  return p;
}

struct J492P16 { long long a; long long b; } __attribute__((packed));
long long helper_j492_call (int k, struct J492P16 p) {
  return k + p.a + p.b;
}
long long helper_j492_two (int k, struct J492P16 p, struct J492P16 q) {
  return k + p.a + p.b + q.a + q.b;
}
struct J492P16 helper_j492_make (int k) {
  struct J492P16 p = { k + 1, k + 2 };
  return p;
}

struct J494P { unsigned a : 3; unsigned b : 5; } __attribute__((packed));
int helper_j494_bits (struct J494P p) {
  return (int)p.a * 10 + (int)p.b;
}

struct J497Z { char a; long long : 0; char b; } __attribute__((packed));
int helper_j497_sum (struct J497Z p) {
  return (int)p.a + (int)p.b;
}
static int (*helper_cb_j497) (struct J497Z);
void helper_set_cb_j497 (int (*cb) (struct J497Z)) {
  helper_cb_j497 = cb;
}
int helper_call_cb_j497 (void) {
  struct J497Z p;
  p.a = 1;
  p.b = 2;
  return helper_cb_j497(p);
}

union J498U { double d; char c; } __attribute__((packed));
double helper_j498_sum (union J498U u) {
  return u.d;
}
union J498U helper_j498_make (double d) {
  union J498U u;
  u.d = d;
  return u;
}

struct J499I { char c; int i; } __attribute__((packed));
struct J499O { struct J499I s; } __attribute__((packed));
int helper_j499_sum (struct J499O o) {
  return (int)o.s.c + o.s.i;
}
static int (*helper_cb_j499) (struct J499O);
void helper_set_cb_j499 (int (*cb) (struct J499O)) {
  helper_cb_j499 = cb;
}
int helper_call_cb_j499 (void) {
  struct J499O o;
  o.s.c = 1;
  o.s.i = 2;
  return helper_cb_j499(o);
}

struct J502I { char c; int i; } __attribute__((packed));
struct J502O { struct J502I a; struct J502I b; } __attribute__((packed));
static struct J502O (*helper_cb_j502) (struct J502I);
void helper_set_cb_j502 (struct J502O (*cb) (struct J502I)) {
  helper_cb_j502 = cb;
}
int helper_call_cb_j502 (void) {
  struct J502I i = { 1, 2 };
  struct J502O o = helper_cb_j502(i);
  return (int)o.a.c + o.a.i + (int)o.b.c + o.b.i;
}

struct J503A { int a[2]; } __attribute__((packed));
int helper_j503_sum (struct J503A p) {
  return p.a[0] + p.a[1];
}
static int (*helper_cb_j503) (struct J503A);
void helper_set_cb_j503 (int (*cb) (struct J503A)) {
  helper_cb_j503 = cb;
}
int helper_call_cb_j503 (void) {
  struct J503A p = { { 1, 2 } };
  return helper_cb_j503(p);
}

struct J505P16 { long long a; long long b; } __attribute__((packed));
static struct J505P16 (*helper_cb_j505) (int);
void helper_set_cb_j505 (struct J505P16 (*cb) (int)) {
  helper_cb_j505 = cb;
}
long long helper_call_cb_j505 (void) {
  struct J505P16 p = helper_cb_j505(5);
  return p.a + p.b;
}

struct J506P16 { long long a; long long b; } __attribute__((packed));
static struct J506P16 (*helper_cb_j506) (int, int);
void helper_set_cb_j506 (struct J506P16 (*cb) (int, int)) {
  helper_cb_j506 = cb;
}
long long helper_call_cb_j506 (void) {
  struct J506P16 p = helper_cb_j506(5, 7);
  return p.a + p.b;
}

struct J507I { int a; int b; };
struct J507O { struct J507I s; } __attribute__((packed));
int helper_j507_sum (struct J507O o) {
  return o.s.a + o.s.b;
}
static int (*helper_cb_j507) (struct J507O);
void helper_set_cb_j507 (int (*cb) (struct J507O)) {
  helper_cb_j507 = cb;
}
int helper_call_cb_j507 (void) {
  struct J507O o;
  o.s.a = 1;
  o.s.b = 2;
  return helper_cb_j507(o);
}

struct J508P { char a; int b __attribute__((aligned(8))); } __attribute__((packed));
int helper_j508_size (void) { return (int)sizeof(struct J508P); }
int helper_j508_off (void) { return (int)offsetof(struct J508P, b); }
int helper_j508_align (void) { return (int)_Alignof(struct J508P); }

union J509U { char c; int i __attribute__((aligned(8))); } __attribute__((packed));
int helper_j509_size (void) { return (int)sizeof(union J509U); }
int helper_j509_off (void) { return (int)offsetof(union J509U, i); }
int helper_j509_align (void) { return (int)_Alignof(union J509U); }

struct J510A { char a; int b __attribute__((aligned(4))); char c; } __attribute__((packed));
int helper_j510_size (void) { return (int)sizeof(struct J510A); }
int helper_j510_off (void) { return (int)offsetof(struct J510A, b); }
int helper_j510_align (void) { return (int)_Alignof(struct J510A); }
int helper_j510_sum (struct J510A p) {
  return (int)p.a + p.b + (int)p.c;
}
static int (*helper_cb_j510) (struct J510A);
void helper_set_cb_j510 (int (*cb) (struct J510A)) {
  helper_cb_j510 = cb;
}
int helper_call_cb_j510 (void) {
  struct J510A p;
  p.a = 1;
  p.b = 2;
  p.c = 3;
  return helper_cb_j510(p);
}

struct J512O { struct J508P nested; } __attribute__((packed));
int helper_j512_size (void) { return (int)sizeof(struct J512O); }
int helper_j512_align (void) { return (int)_Alignof(struct J512O); }
int helper_j512_off (void) { return (int)offsetof(struct J512O, nested); }

#pragma pack(push, 1)
union J513U { char c; int i __attribute__((aligned(4))); };
#pragma pack(pop)
int helper_j513_size (void) { return (int)sizeof(union J513U); }
int helper_j513_off (void) { return (int)offsetof(union J513U, i); }
int helper_j513_align (void) { return (int)_Alignof(union J513U); }

struct J514A { char a; int b __attribute__((aligned(8))); } __attribute__((packed));
struct __attribute__((packed)) J514B { char a; int b __attribute__((aligned(8))); };
typedef struct __attribute__((packed)) { char a; int b __attribute__((aligned(8))); } J514C;
int helper_j514_size (void) {
  return (int)(sizeof(struct J514A) + sizeof(struct J514B) + sizeof(J514C));
}
int helper_j514_off (void) {
  return (int)(offsetof(struct J514A, b) + offsetof(struct J514B, b) +
               offsetof(J514C, b));
}

struct J515P { char a; int b __attribute__((aligned(2))); char c; } __attribute__((packed));
int helper_j515_size (void) { return (int)sizeof(struct J515P); }
int helper_j515_off (void) { return (int)offsetof(struct J515P, b); }
int helper_j515_align (void) { return (int)_Alignof(struct J515P); }
int helper_j515_sum (struct J515P p) {
  return (int)p.a + p.b + (int)p.c;
}
static int (*helper_cb_j515) (struct J515P);
void helper_set_cb_j515 (int (*cb) (struct J515P)) {
  helper_cb_j515 = cb;
}
int helper_call_cb_j515 (void) {
  struct J515P p;
  p.a = 1;
  p.b = 2;
  p.c = 3;
  return helper_cb_j515(p);
}

struct J516D { double d; } __attribute__((packed));
double helper_j516_sum (struct J516D p) {
  return p.d;
}
static double (*helper_cb_j516) (struct J516D);
void helper_set_cb_j516 (double (*cb) (struct J516D)) {
  helper_cb_j516 = cb;
}
double helper_call_cb_j516 (void) {
  struct J516D p;
  p.d = 2.5;
  return helper_cb_j516(p);
}

struct J517F { float f; } __attribute__((packed));
float helper_j517_sum (struct J517F p) {
  return p.f;
}
static float (*helper_cb_j517) (struct J517F);
void helper_set_cb_j517 (float (*cb) (struct J517F)) {
  helper_cb_j517 = cb;
}
float helper_call_cb_j517 (void) {
  struct J517F p;
  p.f = 2.5f;
  return helper_cb_j517(p);
}

struct J518M { int i; char pad[4]; double d; } __attribute__((packed));
double helper_j518_sum (struct J518M p) {
  return p.i + p.d;
}
static double (*helper_cb_j518) (struct J518M);
void helper_set_cb_j518 (double (*cb) (struct J518M)) {
  helper_cb_j518 = cb;
}
double helper_call_cb_j518 (void) {
  struct J518M p;
  p.i = 1;
  p.d = 2.5;
  return helper_cb_j518(p);
}

struct J519M { int i; double d; } __attribute__((packed));
int helper_j519_size (void) { return (int)sizeof(struct J519M); }
int helper_j519_off (void) { return (int)offsetof(struct J519M, d); }
int helper_j519_align (void) { return (int)_Alignof(struct J519M); }
double helper_j519_sum (struct J519M p) {
  return p.i + p.d;
}

#pragma pack(push, 1)
struct J520P { char a; int b __attribute__((aligned(4))); char c; };
#pragma pack(pop)
int helper_j520_size (void) { return (int)sizeof(struct J520P); }
int helper_j520_off (void) { return (int)offsetof(struct J520P, b); }
int helper_j520_align (void) { return (int)_Alignof(struct J520P); }
int helper_j520_sum (struct J520P p) {
  return (int)p.a + p.b + (int)p.c;
}
static int (*helper_cb_j520) (struct J520P);
void helper_set_cb_j520 (int (*cb) (struct J520P)) {
  helper_cb_j520 = cb;
}
int helper_call_cb_j520 (void) {
  struct J520P p;
  p.a = 1;
  p.b = 2;
  p.c = 3;
  return helper_cb_j520(p);
}

#pragma pack(push, 2)
struct J521P { char a; int b __attribute__((aligned(8))); char c; } __attribute__((packed));
struct J521A { char a; int b; } __attribute__((packed));
#pragma pack(pop)
int helper_j521_p_size (void) { return (int)sizeof(struct J521P); }
int helper_j521_p_off (void) { return (int)offsetof(struct J521P, b); }
int helper_j521_p_offc (void) { return (int)offsetof(struct J521P, c); }
int helper_j521_p_align (void) { return (int)_Alignof(struct J521P); }
int helper_j521_a_size (void) { return (int)sizeof(struct J521A); }
int helper_j521_a_off (void) { return (int)offsetof(struct J521A, b); }
int helper_j521_a_align (void) { return (int)_Alignof(struct J521A); }
int helper_j521_a_sum (struct J521A p) {
  return (int)p.a + p.b;
}
static int (*helper_cb_j521) (struct J521A);
void helper_set_cb_j521 (int (*cb) (struct J521A)) {
  helper_cb_j521 = cb;
}
int helper_call_cb_j521 (void) {
  struct J521A p;
  p.a = 1;
  p.b = 2;
  return helper_cb_j521(p);
}

#pragma pack(push, 4)
struct J522P { char a; int b __attribute__((aligned(8))); char c; } __attribute__((packed));
#pragma pack(pop)
int helper_j522_size (void) { return (int)sizeof(struct J522P); }
int helper_j522_off (void) { return (int)offsetof(struct J522P, b); }
int helper_j522_offc (void) { return (int)offsetof(struct J522P, c); }
int helper_j522_align (void) { return (int)_Alignof(struct J522P); }
int helper_j522_sum (struct J522P p) {
  return (int)p.a + p.b + (int)p.c;
}
static int (*helper_cb_j522) (struct J522P);
void helper_set_cb_j522 (int (*cb) (struct J522P)) {
  helper_cb_j522 = cb;
}
int helper_call_cb_j522 (void) {
  struct J522P p;
  p.a = 1;
  p.b = 2;
  p.c = 3;
  return helper_cb_j522(p);
}

int helper_j521_p_sum (struct J521P p) {
  return (int)p.a + p.b + (int)p.c;
}
static int (*helper_cb_j521p) (struct J521P);
void helper_set_cb_j521p (int (*cb) (struct J521P)) {
  helper_cb_j521p = cb;
}
int helper_call_cb_j521p (void) {
  struct J521P p;
  p.a = 1;
  p.b = 2;
  p.c = 3;
  return helper_cb_j521p(p);
}

#pragma pack(push, 4)
union J523U { char c; int i __attribute__((aligned(8))); } __attribute__((packed));
#pragma pack(pop)
int helper_j523_size (void) { return (int)sizeof(union J523U); }
int helper_j523_off (void) { return (int)offsetof(union J523U, i); }
int helper_j523_align (void) { return (int)_Alignof(union J523U); }

struct J524A { char a; int b __attribute__((aligned(8))); char c; } __attribute__((packed, aligned(2)));
int helper_j524_size (void) { return (int)sizeof(struct J524A); }
int helper_j524_off (void) { return (int)offsetof(struct J524A, b); }
int helper_j524_offc (void) { return (int)offsetof(struct J524A, c); }
int helper_j524_align (void) { return (int)_Alignof(struct J524A); }

union J525U { char c; int i __attribute__((aligned(4))); } __attribute__((packed));
int helper_j525_size (void) { return (int)sizeof(union J525U); }
int helper_j525_off (void) { return (int)offsetof(union J525U, i); }
int helper_j525_align (void) { return (int)_Alignof(union J525U); }

#pragma pack(push, 2)
struct J526P { char a; int b __attribute__((aligned(8))); char c; };
#pragma pack(pop)
int helper_j526_size (void) { return (int)sizeof(struct J526P); }
int helper_j526_off (void) { return (int)offsetof(struct J526P, b); }
int helper_j526_offc (void) { return (int)offsetof(struct J526P, c); }
int helper_j526_align (void) { return (int)_Alignof(struct J526P); }
int helper_j526_sum (struct J526P p) {
  return (int)p.a + p.b + (int)p.c;
}

struct J527I { char c; int i; } __attribute__((packed));
static struct J527I (*helper_cb_j527) (void);
void helper_set_cb_j527 (struct J527I (*cb) (void)) {
  helper_cb_j527 = cb;
}
int helper_call_cb_j527 (void) {
  struct J527I r = helper_cb_j527();
  return (int)r.c + r.i;
}

struct J528P { char c; int i; } __attribute__((packed));
static struct J528P (*helper_cb_j528) (struct J528P, struct J528P, struct J528P);
void helper_set_cb_j528 (struct J528P (*cb) (struct J528P, struct J528P, struct J528P)) {
  helper_cb_j528 = cb;
}
int helper_call_cb_j528 (void) {
  struct J528P a = { 1, 2 };
  struct J528P b = { 3, 4 };
  struct J528P c = { 5, 6 };
  struct J528P r = helper_cb_j528(a, b, c);
  return (int)r.c + r.i;
}

struct J529P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j529) (int, struct J529P, struct J529P, struct J529P);
void helper_set_cb_j529 (int (*cb) (int, struct J529P, struct J529P, struct J529P)) {
  helper_cb_j529 = cb;
}
int helper_call_cb_j529 (void) {
  struct J529P a = { 1, 2 };
  struct J529P b = { 3, 4 };
  struct J529P c = { 5, 6 };
  return helper_cb_j529(10, a, b, c);
}

struct J530P { char c; int i; } __attribute__((packed));
static struct J530P (*helper_cb_j530) (int, struct J530P);
void helper_set_cb_j530 (struct J530P (*cb) (int, struct J530P)) {
  helper_cb_j530 = cb;
}
int helper_call_cb_j530 (void) {
  struct J530P p = { 1, 2 };
  struct J530P r = helper_cb_j530(10, p);
  return (int)r.c + r.i;
}

struct J532P { char c; int i; } __attribute__((packed));
static struct J532P (*helper_cb_j532) (double, struct J532P);
void helper_set_cb_j532 (struct J532P (*cb) (double, struct J532P)) {
  helper_cb_j532 = cb;
}
int helper_call_cb_j532 (void) {
  struct J532P p = { 1, 2 };
  struct J532P r = helper_cb_j532(3.5, p);
  return (int)r.c + r.i;
}

struct J533P { char c; int i; } __attribute__((packed));
static struct J533P (*helper_cb_j533) (struct J533P, int);
void helper_set_cb_j533 (struct J533P (*cb) (struct J533P, int)) {
  helper_cb_j533 = cb;
}
int helper_call_cb_j533 (void) {
  struct J533P p = { 1, 2 };
  struct J533P r = helper_cb_j533(p, 10);
  return (int)r.c + r.i;
}

struct J534P { char c; int i; } __attribute__((packed));
static struct J534P (*helper_cb_j534) (float, struct J534P);
void helper_set_cb_j534 (struct J534P (*cb) (float, struct J534P)) {
  helper_cb_j534 = cb;
}
int helper_call_cb_j534 (void) {
  struct J534P p = { 1, 2 };
  struct J534P r = helper_cb_j534(3.5f, p);
  return (int)r.c + r.i;
}

struct J535P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j535) (struct J535P, struct J535P, struct J535P);
void helper_set_cb_j535 (int (*cb) (struct J535P, struct J535P, struct J535P)) {
  helper_cb_j535 = cb;
}
int helper_call_cb_j535 (void) {
  struct J535P a = { 1, 2 };
  struct J535P b = { 3, 4 };
  struct J535P c = { 5, 6 };
  return helper_cb_j535(a, b, c);
}

struct J536P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j536) (struct J536P *, struct J536P);
void helper_set_cb_j536 (int (*cb) (struct J536P *, struct J536P)) {
  helper_cb_j536 = cb;
}
int helper_call_cb_j536 (void) {
  struct J536P p = { 1, 2 };
  struct J536P q = { 3, 4 };
  return helper_cb_j536(&p, q);
}

struct J537P { char c; int i; } __attribute__((packed));
static struct J537P (*helper_cb_j537) (struct J537P *, struct J537P);
void helper_set_cb_j537 (struct J537P (*cb) (struct J537P *, struct J537P)) {
  helper_cb_j537 = cb;
}
int helper_call_cb_j537 (void) {
  struct J537P p = { 1, 2 };
  struct J537P q = { 3, 4 };
  struct J537P r = helper_cb_j537(&p, q);
  return (int)r.c + r.i;
}

struct J538P { char c; int i; } __attribute__((packed));
static struct J538P (*helper_cb_j538) (struct J538P, struct J538P *);
void helper_set_cb_j538 (struct J538P (*cb) (struct J538P, struct J538P *)) {
  helper_cb_j538 = cb;
}
int helper_call_cb_j538 (void) {
  struct J538P p = { 1, 2 };
  struct J538P q = { 3, 4 };
  struct J538P r = helper_cb_j538(p, &q);
  return (int)r.c + r.i;
}

struct J539P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j539) (struct J539P, struct J539P *);
void helper_set_cb_j539 (int (*cb) (struct J539P, struct J539P *)) {
  helper_cb_j539 = cb;
}
int helper_call_cb_j539 (void) {
  struct J539P p = { 1, 2 };
  struct J539P q = { 3, 4 };
  return helper_cb_j539(p, &q);
}

struct J540P { char c; int i; } __attribute__((packed));
static int helper_j540_double (int x) { return x * 2; }
static int (*helper_cb_j540) (int (*)(int), struct J540P);
void helper_set_cb_j540 (int (*cb) (int (*)(int), struct J540P)) {
  helper_cb_j540 = cb;
}
int helper_call_cb_j540 (void) {
  struct J540P p = { 1, 2 };
  return helper_cb_j540(helper_j540_double, p);
}

struct J541P { char c; int i; } __attribute__((packed));
static void *(*helper_cb_j541) (int, struct J541P);
void helper_set_cb_j541 (void *(*cb) (int, struct J541P)) {
  helper_cb_j541 = cb;
}
unsigned long helper_call_cb_j541 (void) {
  struct J541P p = { 1, 2 };
  return (unsigned long)helper_cb_j541(10, p);
}

struct J542P { char c; int i; } __attribute__((packed));
static float (*helper_cb_j542) (int, struct J542P);
void helper_set_cb_j542 (float (*cb) (int, struct J542P)) {
  helper_cb_j542 = cb;
}
float helper_call_cb_j542 (void) {
  struct J542P p = { 1, 2 };
  return helper_cb_j542(10, p);
}

struct J543P { char c; int i; } __attribute__((packed));
static void (*helper_cb_j543) (int, struct J543P);
void helper_set_cb_j543 (void (*cb) (int, struct J543P)) {
  helper_cb_j543 = cb;
}
void helper_call_cb_j543 (void) {
  struct J543P p = { 1, 2 };
  helper_cb_j543(10, p);
}

struct J544P { char c; int i; } __attribute__((packed));
static void (*helper_cb_j544) (struct J544P, struct J544P, struct J544P);
void helper_set_cb_j544 (void (*cb) (struct J544P, struct J544P, struct J544P)) {
  helper_cb_j544 = cb;
}
void helper_call_cb_j544 (void) {
  struct J544P a = { 1, 2 };
  struct J544P b = { 3, 4 };
  struct J544P c = { 5, 6 };
  helper_cb_j544(a, b, c);
}

struct J545P { char c; int i; } __attribute__((packed));
static double (*helper_cb_j545) (struct J545P, struct J545P, struct J545P);
void helper_set_cb_j545 (double (*cb) (struct J545P, struct J545P, struct J545P)) {
  helper_cb_j545 = cb;
}
double helper_call_cb_j545 (void) {
  struct J545P a = { 1, 2 };
  struct J545P b = { 3, 4 };
  struct J545P c = { 5, 6 };
  return helper_cb_j545(a, b, c);
}

struct J546P { char c; int i; } __attribute__((packed));
static void *(*helper_cb_j546) (struct J546P, struct J546P);
void helper_set_cb_j546 (void *(*cb) (struct J546P, struct J546P)) {
  helper_cb_j546 = cb;
}
unsigned long helper_call_cb_j546 (void) {
  struct J546P a = { 1, 2 };
  struct J546P b = { 3, 4 };
  return (unsigned long)helper_cb_j546(a, b);
}

struct J547P { char c; int i; } __attribute__((packed));
static _Bool (*helper_cb_j547) (struct J547P);
void helper_set_cb_j547 (_Bool (*cb) (struct J547P)) {
  helper_cb_j547 = cb;
}
int helper_call_cb_j547 (void) {
  struct J547P p = { 1, 2 };
  return helper_cb_j547(p) ? 1 : 0;
}

struct J548P { char c; int i; } __attribute__((packed));
static int helper_j548_double (int x) { return x * 2; }
static struct J548P (*helper_cb_j548) (int (*)(int), struct J548P);
void helper_set_cb_j548 (struct J548P (*cb) (int (*)(int), struct J548P)) {
  helper_cb_j548 = cb;
}
int helper_call_cb_j548 (void) {
  struct J548P p = { 1, 2 };
  struct J548P r = helper_cb_j548(helper_j548_double, p);
  return (int)r.c + r.i;
}

struct J549P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j549) (struct J549P *, struct J549P, struct J549P);
void helper_set_cb_j549 (int (*cb) (struct J549P *, struct J549P, struct J549P)) {
  helper_cb_j549 = cb;
}
int helper_call_cb_j549 (void) {
  struct J549P p = { 1, 2 };
  struct J549P q = { 3, 4 };
  struct J549P r = { 5, 6 };
  return helper_cb_j549(&p, q, r);
}

struct J550P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j550) (_Bool, struct J550P);
void helper_set_cb_j550 (int (*cb) (_Bool, struct J550P)) {
  helper_cb_j550 = cb;
}
int helper_call_cb_j550 (int v) {
  struct J550P p = { 1, 2 };
  return helper_cb_j550(v != 0, p);
}

struct J551P { char c; int i; } __attribute__((packed));
static struct J551P (*helper_cb_j551) (_Bool, struct J551P);
void helper_set_cb_j551 (struct J551P (*cb) (_Bool, struct J551P)) {
  helper_cb_j551 = cb;
}
int helper_call_cb_j551 (int v) {
  struct J551P p = { 1, 2 };
  struct J551P r = helper_cb_j551(v != 0, p);
  return (int)r.c + r.i;
}

struct J552P { char c; int i; } __attribute__((packed));
static long long (*helper_cb_j552) (long long, struct J552P);
void helper_set_cb_j552 (long long (*cb) (long long, struct J552P)) {
  helper_cb_j552 = cb;
}
long long helper_call_cb_j552 (void) {
  struct J552P p = { 1, 2 };
  return helper_cb_j552(4294967296LL, p);
}

struct J553P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j553) (signed char, struct J553P);
void helper_set_cb_j553 (int (*cb) (signed char, struct J553P)) {
  helper_cb_j553 = cb;
}
int helper_call_cb_j553 (void) {
  struct J553P p = { 1, 2 };
  return helper_cb_j553(-5, p);
}

enum J554E { J554_NEG = -5, J554_POS = 2 };
struct J554P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j554) (enum J554E, struct J554P);
void helper_set_cb_j554 (int (*cb) (enum J554E, struct J554P)) {
  helper_cb_j554 = cb;
}
int helper_call_cb_j554 (void) {
  struct J554P p = { 1, 2 };
  return helper_cb_j554(J554_NEG, p);
}

struct J555P { char c; int i; } __attribute__((packed));
static _Bool (*helper_cb_j555) (int, struct J555P);
void helper_set_cb_j555 (_Bool (*cb) (int, struct J555P)) {
  helper_cb_j555 = cb;
}
int helper_call_cb_j555 (int v) {
  struct J555P p = { 1, 2 };
  return helper_cb_j555(v, p) ? 1 : 0;
}

enum J556E { J556_NEG = -5, J556_POS = 2 };
struct J556P { char c; int i; } __attribute__((packed));
static enum J556E (*helper_cb_j556) (int, struct J556P);
void helper_set_cb_j556 (enum J556E (*cb) (int, struct J556P)) {
  helper_cb_j556 = cb;
}
int helper_call_cb_j556 (int v) {
  struct J556P p = { 1, 2 };
  return (int)helper_cb_j556(v, p);
}

typedef int (*J557FN) (int);
struct J557P { char c; int i; } __attribute__((packed));
static J557FN (*helper_cb_j557) (int, struct J557P);
void helper_set_cb_j557 (J557FN (*cb) (int, struct J557P)) {
  helper_cb_j557 = cb;
}
int helper_call_cb_j557 (void) {
  struct J557P p = { 1, 2 };
  J557FN fn = helper_cb_j557(10, p);
  return fn != 0 ? fn(-7) : -1;
}

enum J558E { J558_NEG = -5, J558_POS = 2 };
struct J558P { char c; int i; } __attribute__((packed));
static enum J558E (*helper_cb_j558) (struct J558P);
void helper_set_cb_j558 (enum J558E (*cb) (struct J558P)) {
  helper_cb_j558 = cb;
}
int helper_call_cb_j558 (void) {
  struct J558P p = { 1, 2 };
  return (int)helper_cb_j558(p);
}

struct J559P { char c; int i; } __attribute__((packed));
static float (*helper_cb_j559) (struct J559P, struct J559P);
void helper_set_cb_j559 (float (*cb) (struct J559P, struct J559P)) {
  helper_cb_j559 = cb;
}
float helper_call_cb_j559 (void) {
  struct J559P a = { 1, 2 };
  struct J559P b = { 3, 4 };
  return helper_cb_j559(a, b);
}

struct J560P { char c; int i; } __attribute__((packed));
static signed char (*helper_cb_j560) (int, struct J560P);
void helper_set_cb_j560 (signed char (*cb) (int, struct J560P)) {
  helper_cb_j560 = cb;
}
int helper_call_cb_j560 (int v) {
  struct J560P p = { 1, 2 };
  return (int)helper_cb_j560(v, p);
}

struct J561P { char c; int i; } __attribute__((packed));
static unsigned char (*helper_cb_j561) (int, struct J561P);
void helper_set_cb_j561 (unsigned char (*cb) (int, struct J561P)) {
  helper_cb_j561 = cb;
}
int helper_call_cb_j561 (int v) {
  struct J561P p = { 1, 2 };
  return (int)helper_cb_j561(v, p);
}

struct J562P { char c; int i; } __attribute__((packed));
static long long (*helper_cb_j562) (int, struct J562P);
void helper_set_cb_j562 (long long (*cb) (int, struct J562P)) {
  helper_cb_j562 = cb;
}
long long helper_call_cb_j562 (void) {
  struct J562P p = { 1, 2 };
  return helper_cb_j562(0, p);
}

struct J563P { char c; int i; } __attribute__((packed));
static float (*helper_cb_j563) (int, struct J563P);
void helper_set_cb_j563 (float (*cb) (int, struct J563P)) {
  helper_cb_j563 = cb;
}
float helper_call_cb_j563 (int v) {
  struct J563P p = { 1, 2 };
  return helper_cb_j563(v, p);
}

struct J564P { char c; int i; } __attribute__((packed));
static unsigned short (*helper_cb_j564) (int, struct J564P);
void helper_set_cb_j564 (unsigned short (*cb) (int, struct J564P)) {
  helper_cb_j564 = cb;
}
int helper_call_cb_j564 (int v) {
  struct J564P p = { 1, 2 };
  return (int)helper_cb_j564(v, p);
}

struct J565P { char c; int i; } __attribute__((packed));
static int (*helper_cb_j565) (float, struct J565P, struct J565P);
void helper_set_cb_j565 (int (*cb) (float, struct J565P, struct J565P)) {
  helper_cb_j565 = cb;
}
int helper_call_cb_j565 (void) {
  struct J565P a = { 1, 2 };
  struct J565P b = { 3, 4 };
  return helper_cb_j565(3.5f, a, b);
}

struct J566P { char c; int i; } __attribute__((packed));
struct J566Q { int a; int b; };
static struct J566P (*helper_cb_j566) (int, struct J566P);
void helper_set_cb_j566 (struct J566P (*cb) (int, struct J566P)) {
  helper_cb_j566 = cb;
}
int helper_call_cb_j566 (void) {
  struct J566P p = { 1, 2 };
  struct J566P r = helper_cb_j566(10, p);
  return (int)r.c + r.i;
}

struct J567P { char c; int i; } __attribute__((packed));
struct J567Q { int a; int b; };
static struct J567P (*helper_cb_j567) (struct J567P);
void helper_set_cb_j567 (struct J567P (*cb) (struct J567P)) {
  helper_cb_j567 = cb;
}
int helper_call_cb_j567 (void) {
  struct J567P p = { 1, 2 };
  struct J567P r = helper_cb_j567(p);
  return (int)r.c + r.i;
}

struct J568B { _Bool b; } __attribute__((packed));
int helper_j568_flag (struct J568B p) {
  return p.b ? 1 : 0;
}
static _Bool (*helper_cb_j568) (struct J568B);
void helper_set_cb_j568 (_Bool (*cb) (struct J568B)) {
  helper_cb_j568 = cb;
}
int helper_call_cb_j568 (int v) {
  struct J568B p;
  p.b = v != 0;
  return helper_cb_j568(p) ? 1 : 0;
}

struct J569 { void *p; } __attribute__((packed));
void *helper_j569_get (struct J569 s) {
  return s.p;
}
static void *(*helper_cb_j569) (struct J569);
void helper_set_cb_j569 (void *(*cb) (struct J569)) {
  helper_cb_j569 = cb;
}
unsigned long helper_call_cb_j569 (void) {
  struct J569 s;
  s.p = (void *)0x1234;
  return (unsigned long)helper_cb_j569(s);
}

struct J570P { char c; int i; } __attribute__((packed));
static struct J570P (*helper_cb_j570) (int, struct J570P, struct J570P);
void helper_set_cb_j570 (struct J570P (*cb) (int, struct J570P, struct J570P)) {
  helper_cb_j570 = cb;
}
int helper_call_cb_j570 (void) {
  struct J570P a = { 1, 2 };
  struct J570P b = { 3, 4 };
  struct J570P r = helper_cb_j570(10, a, b);
  return (int)r.c + r.i;
}

struct J571P { char c; int i; } __attribute__((packed));
static struct J571P (*helper_cb_j571) (int, struct J571P, struct J571P, struct J571P);
void helper_set_cb_j571 (struct J571P (*cb) (int, struct J571P, struct J571P, struct J571P)) {
  helper_cb_j571 = cb;
}
int helper_call_cb_j571 (void) {
  struct J571P a = { 1, 2 };
  struct J571P b = { 3, 4 };
  struct J571P c = { 5, 6 };
  struct J571P r = helper_cb_j571(10, a, b, c);
  return (int)r.c + r.i;
}

struct J572P { char c; int i; } __attribute__((packed));
static struct J572P (*helper_cb_j572) (double, struct J572P, struct J572P, struct J572P);
void helper_set_cb_j572 (struct J572P (*cb) (double, struct J572P, struct J572P, struct J572P)) {
  helper_cb_j572 = cb;
}
int helper_call_cb_j572 (void) {
  struct J572P a = { 1, 2 };
  struct J572P b = { 3, 4 };
  struct J572P c = { 5, 6 };
  struct J572P r = helper_cb_j572(3.5, a, b, c);
  return (int)r.c + r.i;
}

struct J573P { char c; int i; } __attribute__((packed));
static struct J573P (*helper_cb_j573) (struct J573P *, struct J573P, struct J573P);
void helper_set_cb_j573 (struct J573P (*cb) (struct J573P *, struct J573P, struct J573P)) {
  helper_cb_j573 = cb;
}
int helper_call_cb_j573 (void) {
  struct J573P p = { 1, 2 };
  struct J573P q = { 3, 4 };
  struct J573P r = { 5, 6 };
  struct J573P out = helper_cb_j573(&p, q, r);
  return (int)out.c + out.i;
}

struct J574S { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J574P { char c; int i; } __attribute__((packed));
static struct J574S (*helper_cb_j574) (int, struct J574P);
void helper_set_cb_j574 (struct J574S (*cb) (int, struct J574P)) {
  helper_cb_j574 = cb;
}
long long helper_call_cb_j574 (void) {
  struct J574P p = { 1, 2 };
  struct J574S s = helper_cb_j574(10, p);
  return (long long)s.a + s.b + s.c + s.d + s.e;
}

struct J575S { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J575P { char c; int i; } __attribute__((packed));
static struct J575S (*helper_cb_j575) (int, struct J575P, struct J575P, struct J575P);
void helper_set_cb_j575 (struct J575S (*cb) (int, struct J575P, struct J575P, struct J575P)) {
  helper_cb_j575 = cb;
}
long long helper_call_cb_j575 (void) {
  struct J575P a = { 1, 2 };
  struct J575P b = { 3, 4 };
  struct J575P c = { 5, 6 };
  struct J575S s = helper_cb_j575(10, a, b, c);
  return (long long)s.a + s.b + s.c + s.d + s.e;
}

struct J576S { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J576P { char c; int i; } __attribute__((packed));
struct J576S helper_j576_make (int k, struct J576P a, struct J576P b, struct J576P c) {
  struct J576S s;
  s.a = a.c + b.c + c.c;
  s.b = a.i + b.i + c.i + k;
  s.c = 3;
  s.d = 4;
  s.e = 5;
  return s;
}

struct J577S { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J577P { char c; int i; } __attribute__((packed));
struct J577S helper_j577_make (int k, struct J577P a, struct J577P b,
                               struct J577P c, struct J577P d, struct J577P e) {
  struct J577S s;
  s.a = a.c + b.c + c.c + d.c + e.c;
  s.b = a.i + b.i + c.i + d.i + e.i + k;
  s.c = 3;
  s.d = 4;
  s.e = 5;
  return s;
}

struct J578P { char c; int i; } __attribute__((packed));
int helper_j578_sum5 (struct J578P a, struct J578P b, struct J578P c,
                      struct J578P d, struct J578P e) {
  return (int)a.c + a.i + (int)b.c + b.i + (int)c.c + c.i +
         (int)d.c + d.i + (int)e.c + e.i;
}

int helper_j578_sum1 (struct J578P a) {
  return (int)a.c + a.i;
}

struct J579P { char c; int i; } __attribute__((packed));
static long long (*helper_cb_j579) (struct J579P, struct J579P);
void helper_set_cb_j579 (long long (*cb) (struct J579P, struct J579P)) {
  helper_cb_j579 = cb;
}
long long helper_call_cb_j579 (void) {
  struct J579P a = { 1, 2 };
  struct J579P b = { 3, 4 };
  return helper_cb_j579(a, b);
}

struct J580P { char a; long long b; int c; short d; char e; } __attribute__((packed));
static int (*helper_cb_j580) (struct J580P, struct J580P, struct J580P);
void helper_set_cb_j580 (int (*cb) (struct J580P, struct J580P, struct J580P)) {
  helper_cb_j580 = cb;
}
int helper_call_cb_j580 (void) {
  struct J580P x = { 1, 2, 3, 4, 5 };
  struct J580P y = { 10, 20, 30, 40, 50 };
  struct J580P z = { 100, 200, 300, 400, 50 };
  return helper_cb_j580(x, y, z);
}

struct J581P { char a; long long b; int c; short d; char e; } __attribute__((packed));
static struct J581P (*helper_cb_j581) (struct J581P, struct J581P, struct J581P);
void helper_set_cb_j581 (struct J581P (*cb) (struct J581P, struct J581P, struct J581P)) {
  helper_cb_j581 = cb;
}
long long helper_call_cb_j581 (void) {
  struct J581P x = { 1, 2, 3, 4, 5 };
  struct J581P y = { 10, 20, 30, 40, 50 };
  struct J581P z = { 100, 200, 300, 400, 50 };
  struct J581P r = helper_cb_j581(x, y, z);
  return (long long)r.a + r.b + r.c + r.d + r.e;
}

struct J582P { char a; long long b; int c; short d; char e; } __attribute__((packed));
struct J582P helper_j582_make (struct J582P x, struct J582P y, struct J582P z) {
  struct J582P r;
  r.a = x.a + y.a + z.a;
  r.b = x.b + y.b + z.b;
  r.c = x.c + y.c + z.c;
  r.d = x.d + y.d + z.d;
  r.e = x.e + y.e + z.e;
  return r;
}
