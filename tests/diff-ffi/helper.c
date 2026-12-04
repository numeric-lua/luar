/* Small shared helpers for the FFI differential cases. */
#include <errno.h>

typedef struct { int a; int b; } pair_int;
typedef struct { double x; double y; } pair_double;
typedef struct { int a; double b; } mixed;
#pragma pack(push, 1)
typedef struct { char c; int i; } packed_pair;
#pragma pack(pop)

pair_int pair_int_add (pair_int p, int k) {
  p.a += k;
  p.b += k;
  return p;
}

pair_double pair_double_scale (pair_double p, double k) {
  p.x *= k;
  p.y *= k;
  return p;
}

mixed mixed_swap (mixed m) {
  int value = m.a;
  m.a = (int)m.b;
  m.b = value;
  return m;
}

packed_pair packed_pair_add (packed_pair p, int k) {
  p.c = (char)(p.c + k);
  p.i += k;
  return p;
}

int pair_int_sum (pair_int p) {
  return p.a + p.b;
}

typedef struct { float a; float b; } pair_float;
typedef struct { float a; float b; float c; } triple_float;
typedef struct { double a; int b; } mixed16;
typedef struct { int a; int b; int c; } triple_int;
typedef struct { char c; } single_char;
typedef struct { double a; double b; double c; } big24;

pair_float pair_float_add (pair_float p, float k) {
  p.a += k;
  p.b += k;
  return p;
}

triple_float triple_float_sum (triple_float p, float k) {
  p.a += k;
  p.b += k;
  p.c += k;
  return p;
}

mixed16 mixed16_add (mixed16 p, int k) {
  p.a += k;
  p.b += k;
  return p;
}

triple_int triple_int_sum (triple_int p, int k) {
  p.a += k;
  p.b += k;
  p.c += k;
  return p;
}

single_char single_char_next (single_char p) {
  p.c = (char)(p.c + 1);
  return p;
}

big24 big24_scale (big24 p, double k) {
  p.a *= k;
  p.b *= k;
  p.c *= k;
  return p;
}

#pragma pack(push, 1)
typedef struct { char c; double d; } packed_mixed;
#pragma pack(pop)

packed_mixed packed_mixed_shift (packed_mixed p, double k) {
  p.c = (char)(p.c + 1);
  p.d += k;
  return p;
}

#pragma pack(push, 1)
typedef struct { char a; short b; int c; } packed_triple;
#pragma pack(pop)

packed_triple packed_triple_add (packed_triple p, int k) {
  p.a = (char)(p.a + k);
  p.b = (short)(p.b + k);
  p.c += k;
  return p;
}

/* Extern globals for the data-symbol differential case. */
int diff_global_int = 42;
double diff_global_double = 2.5;
char diff_global_name[16] = "luar";
int diff_global_values[4] = { 10, 20, 30, 40 };
int diff_global_read_int (void) { return diff_global_int; }
void diff_global_set_int (int v) { diff_global_int = v; }
int diff_global_read_value (int i) { return diff_global_values[i]; }
int *diff_global_int_ptr (void) { return &diff_global_int; }
int *diff_global_values_ptr (void) { return diff_global_values; }

/* errno probe for the errno-contract differential case. */
int diff_errno_set (int err, int ret) { errno = err; return ret; }
