-- tests/ffi/403_fast_scalar_calls.lua -- direct scalar call dispatch.
local ok, ffi = pcall(require, "ffi")
if not ok then
  print("ffi/403_fast_scalar_calls: skipped (FFI unavailable)")
  return
end

local H = dofile("tests/helpers.lua")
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
char *strdup (const char *s);
void free (void *p);
void *calloc (size_t n, size_t size);
int getpid (void);
unsigned int rand (void);
void srand (unsigned int seed);
void *memset (void *p, int c, size_t n);
void *memcpy (void *d, const void *s, size_t n);
char *strncpy (char *d, const char *s, size_t n);
double ldexp (double x, int e);
int access (const char *p, int mode);
int pipe (int fd[2]);
int write (int fd, const void *p, size_t n);
int read (int fd, void *p, size_t n);
int close (int fd);
float fabsf (float x);
float sqrtf (float x);
double strtod (const char *s, char **end);
long strtol (const char *s, char **end, int base);
long long strtoll (const char *s, char **end, int base);
]]

H.eq(ffi.C.abs(-7), 7)
H.eq(tonumber(ffi.C.labs(-9)), 9)
H.eq(ffi.C.sqrt(25), 5.0)
H.eq(ffi.C.pow(2, 10), 1024.0)
H.eq(ffi.C.fma(2, 3, 4), 10.0)
H.eq(tonumber(ffi.C.strlen("hello")), 5)
H.check(ffi.C.strcmp("abc", "abd") < 0, "strcmp")
H.eq(ffi.C.strncmp("abc", "abd", 2), 0)
H.check(ffi.C.memcmp("ab", "ac", 2) < 0, "memcmp")
H.eq(ffi.C.atoi("42"), 42)
H.eq(ffi.C.atof("2.5"), 2.5)
local copy = ffi.C.strdup("copy")
H.eq(ffi.string(copy), "copy")
ffi.C.free(copy)
local block = ffi.C.calloc(4, 4)
H.check(block ~= nil, "calloc")
ffi.C.free(block)
H.check(ffi.C.getpid() > 0, "getpid")
ffi.C.srand(1)
local first = ffi.C.rand()
ffi.C.srand(1)
H.eq(ffi.C.rand(), first, "srand/rand deterministic")

local buffer = ffi.new("char[?]", 16)
H.eq(ffi.string(ffi.C.memset(buffer, 65, 4), 4), "AAAA")
ffi.C.memcpy(buffer, "abcd", 4)
H.eq(ffi.string(buffer, 4), "abcd")
ffi.C.strncpy(buffer, "xy", 2)
H.eq(ffi.string(buffer, 2), "xy")
H.eq(ffi.C.ldexp(1.5, 3), 12.0)
H.eq(ffi.C.access("/dev/null", 0), 0)
H.check(ffi.C.access("/definitely/not/here", 0) ~= 0, "access failure")
local fds = ffi.new("int[2]")
H.eq(ffi.C.pipe(fds), 0)
H.eq(tonumber(ffi.C.write(fds[1], "hi", 2)), 2)
local received = ffi.new("char[4]")
H.eq(tonumber(ffi.C.read(fds[0], received, 2)), 2)
H.eq(ffi.string(received, 2), "hi")
ffi.C.close(fds[0])
ffi.C.close(fds[1])

H.eq(ffi.C.fabsf(-2.5), 2.5)
H.eq(ffi.C.sqrtf(9.0), 3.0)
H.eq(ffi.C.strtod("2.5", nil), 2.5)
H.eq(tonumber(ffi.C.strtol("123", nil, 10)), 123)
H.eq(tonumber(ffi.C.strtoll("9000000000", nil, 10)), 9000000000)

print("ffi/403_fast_scalar_calls ok")
