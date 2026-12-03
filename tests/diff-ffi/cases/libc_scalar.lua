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
