/* Small shared helpers for the FFI differential cases. */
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
