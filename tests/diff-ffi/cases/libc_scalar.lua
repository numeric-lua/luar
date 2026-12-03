-- diff-ffi/libc_scalar.lua -- the interpreter's direct scalar call paths.
local ffi = require("ffi")
local function n (v) return string.format("%d", math.floor(tonumber(v))) end
local function f (v) return string.format("%.3f", tonumber(v)) end

ffi.cdef[[
int abs (int);
long labs (long);
double sqrt (double);
double pow (double, double);
double fma (double, double, double);
size_t strlen (const char *s);
int strcmp (const char *a, const char *b);
int strncmp (const char *a, const char *b, size_t n);
int memcmp (const void *a, const void *b, size_t n);
int atoi (const char *s);
double atof (const char *s);
int getpid (void);
unsigned int rand (void);
void srand (unsigned int seed);
void *memset (void *p, int c, size_t n);
void *memcpy (void *d, const void *s, size_t n);
char *strncpy (char *d, const char *s, size_t n);
double ldexp (double x, int e);
int access (const char *p, int mode);
enum { DIFF_CONST_A = 5, DIFF_CONST_B = 7 };
float fabsf (float x);
float sqrtf (float x);
double strtod (const char *s, char **end);
long strtol (const char *s, char **end, int base);
long long strtoll (const char *s, char **end, int base);
]]
print(n(ffi.C.abs(-7)))
print(n(tonumber(ffi.C.labs(-9))))
print(f(ffi.C.sqrt(25)))
print(f(ffi.C.pow(2, 10)))
print(f(ffi.C.fma(2, 3, 4)))
print(n(tonumber(ffi.C.strlen("hello"))))
print(n(ffi.C.strcmp("abc", "abd")))
print(n(ffi.C.strncmp("abc", "abd", 2)))
print(n(ffi.C.memcmp("ab", "ac", 2)))
print(n(ffi.C.atoi("42")))
print(f(ffi.C.atof("2.5")))
print(ffi.C.getpid() > 0 and "pid" or "bad")
ffi.C.srand(1)
print(n(ffi.C.rand()))
local buffer = ffi.new("char[?]", 16)
print(ffi.string(ffi.C.memset(buffer, 65, 4), 4))
ffi.C.memcpy(buffer, "abcd", 4)
print(ffi.string(buffer, 4))
ffi.C.strncpy(buffer, "xy", 2)
print(ffi.string(buffer, 2))
print(f(ffi.C.ldexp(1.5, 3)))
print(n(ffi.C.access("/dev/null", 0)))
print(f(ffi.C.fabsf(-2.5)))
print(f(ffi.C.sqrtf(9.0)))
print(f(ffi.C.strtod("2.5", nil)))
print(n(tonumber(ffi.C.strtol("123", nil, 10))))
print(n(tonumber(ffi.C.strtoll("9000000000", nil, 10))))
print(n(ffi.C.DIFF_CONST_A), n(ffi.C.DIFF_CONST_B))
