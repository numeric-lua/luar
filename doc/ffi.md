# Luar FFI

The Luar FFI is a compact, opt-in implementation of the LuaJIT `ffi`
library for the Lua 5.5 runtime.  It is built on [libffi](https://libffi.org/)
and `dlopen`/`dlsym`, and follows LuaJIT where practical.  This document
describes what is implemented, the exact semantics, and the intentional
differences.

## Building and loading

```sh
make WITH_FFI=1            # builds src/luar with the FFI
./src/luar -e 'local ffi = require "ffi"; print(ffi.sizeof("int"))'
make WITH_FFI=0            # stub: no FFI, luar.features.ffi == false
```

Requirements: libffi 3.8 or newer headers (`#include <ffi.h>`) at build
time, POSIX `dlopen`, a C99 compiler, and the libffi shared library at run
time.  Luar does **not** link against libffi: the entry points are resolved
with `dlopen`/`dlsym` when the FFI module is opened.  Consequently
`libluar.a` has no unresolved libffi symbols and a host embedding Luar does
not need to add `-lffi` to its own link line.  The
implementation is Linux/x86-64 tested; it uses the platform C ABI (System V
on the tested target).

`luar_openlibs()` installs the `ffi` library automatically when the build
has FFI support, and registers it in `package.preload`; both the global
`ffi` and `require("ffi")` work.  A `WITH_FFI=0` build leaves the global
`type()`/`tonumber()` functions untouched and calling `luaopen_ffi()`
directly reports that the feature is absent.

Implementation files:

| File | Contents |
| --- | --- |
| `src/luar_ffi_type.c` | C type objects, interning, layout, representations |
| `src/luar_ffi_parse.c` | lexer and recursive-descent declaration parser |
| `src/luar_ffi.c` | cdata, metamethods, `ffi.*`, finalizers |
| `src/luar_ffi_call.c` | `ffi.C`, `ffi.load`, libffi calls and callbacks |

## Module surface

```lua
local ffi = require "ffi"

ffi.cdef(s)                 -- parse C declarations
ffi.typeof(ct)              -- CType object (also accepts a cdata value)
ffi.istype(ct, obj)         -- C type compatibility check
ffi.sizeof(ct [, nelem])    -- size in bytes
ffi.alignof(ct)             -- alignment in bytes
ffi.offsetof(ct, field)     -- byte offset, plus bit pos/size for bitfields
ffi.new(ct [, ...])         -- allocate a cdata value
ffi.cast(ct, value)         -- scalar/pointer/aggregate conversion
ffi.string(ptr [, len])     -- Lua string from char pointer/array
ffi.copy(dst, src [, len])  -- memcpy-like copy
ffi.fill(dst, len [, c])    -- memset-like fill
ffi.array_totable(a [, n [, off [, step]]]) -- bulk array/pointer -> table
ffi.array_fill(a, src [, n [, doff [, soff [, dstep [, sstep]]]]]) -- bulk table/array -> array
ffi.array_string(a [, n [, off [, step]]]) -- bounded string from a 1-byte array
ffi.array_cstring(a [, n [, off [, step]]]) -- NUL-terminated string from a 1-byte array
ffi.array_iter(a [, n [, off [, step]]]) -- iterator over an array/pointer
ffi.gc(cdata, finalizer)    -- attach a Lua or C finalizer
ffi.metatype(ct, metatable) -- attach a per-struct metatable
ffi.load(name [, global])   -- open a shared library namespace
ffi.errno([new])            -- read/set C errno (int), returns the old value
ffi.abi(name)               -- ABI predicate
ffi.os, ffi.arch            -- "Linux", "x64" on the tested target
ffi.NULL                    -- nil (LuaJIT-compatible)
ffi.C                       -- the default C namespace
```

`ffi.typeof` accepts a C type declaration (an abstract type expression such
as `"int *"`, `"int[4]"`, `"struct Foo"`, or `"int (*)(const char *, int)"`),
a CType object, or a cdata value.  CType objects are ordinary cdata objects
whose textual representation is `ctype<...>`; they are interned per Lua
state, so the same type always yields the same object (`rawequal` is true).
Parsed type strings are cached per Lua state, keyed by the exact spelling
and capped at 1024 entries.  Only successful parses are cached, so a later
`ffi.cdef` can still define a missing typedef or complete a forward struct.

`ffi.sizeof` accepts a CType object, a type string, or a cdata value.  For a
variable-length array it needs the length, either as the second argument or
from the cdata object.  `ffi.alignof` and `ffi.offsetof` accept the same
kind of first argument (the latter only for struct/union types).
`ffi.offsetof` returns the byte offset and, for a bitfield, the storage-unit
offset, the bit position within that unit and the width in bits (LuaJIT's
three-result form).  A member that does not exist returns `nil`, as in
LuaJIT.  It accepts the same dotted/indexed member designators
as the cdef constant expression, for example `ffi.offsetof(T, "i.b")` and
`ffi.offsetof(T, "a[1].x")`; direct field names keep their existing
behaviour.  A bitfield that fills its base type and starts on a
storage boundary is reported like an ordinary member (a single offset).  For
a byte-packed bitfield of at most one byte the offset is the containing byte
and the bit position is relative to that byte; wider packed bitfields use
the base type's storage-unit offset, matching LuaJIT.

`ffi.abi` returns `true` for `"64bit"`, `"le"`, `"fpu"`, `"hardfp"` and
`"gc64"` on the tested x86-64 Linux target, and `false` for unknown
predicates and for `"32bit"`, `"be"`, `"softfp"`, `"eabi"`, `"win"`,
`"dualnum"`, `"pauth"`, and `"uwp"`.

Integer arguments use C conversion rules, matching LuaJIT: a finite Lua
float or numeric cdata is truncated towards zero for lengths (`ffi.sizeof`,
`ffi.new` VLAs, `ffi.string`, `ffi.copy`, `ffi.fill`), the `ffi.fill` byte,
`ffi.errno` and integer cdata array indices.  Float cdata is rejected as an
array index, as in LuaJIT.  Numeric strings, NaN, infinity and values outside
the 64-bit integer range are rejected instead of being silently accepted or
converted through undefined C behaviour.

## Accepted C declarations (`ffi.cdef`)

The parser is a recursive-descent parser over the declaration subset used
by C APIs.  It supports:

* primitive types: `void`, `_Bool`/`bool`, `char`, `short`, `int`, `long`,
  `long long`, the `signed`/`unsigned` variants, `float`, `double`;
* fixed-width/common names: `int8_t` … `uint64_t`, `intptr_t`, `uintptr_t`,
  `size_t`, `ssize_t`, `ptrdiff_t`, `intmax_t`, `uintmax_t`, `time_t`;
* `typedef`, including typedefs of anonymous structs/unions and arrays;
* `struct` and `union`: named, anonymous, nested definitions, multiple
  declarators, arrays as members, anonymous struct/union members (their
  fields are found directly by `ffi.offsetof`/field access);
* `enum`: named and anonymous, explicit and implicit values, values used
  later as integer constant expressions, and enum constants in `ffi.C`;
* pointers to any supported type, fixed arrays `T[N]`, variable-length
  arrays `T[?]` (and `T[]` as an abstract type), multidimensional arrays,
  function types/prototypes with named or abstract parameters, and
  function pointers, e.g. `int (*cb)(const char *, void *)`;
* qualifiers `const`, `volatile`, `restrict`, `__restrict`, GNU spellings
  such as `__const`, and storage specifiers (`typedef`, `extern`, `static`,
  `register`, `auto`, `inline`); qualifiers are accepted and ignored;
* `/* ... */` and `//` comments and semicolon-separated declarations;
* C11 static assertions, `_Static_assert(expr [, "message"]);` and the
  `static_assert` spelling, at file scope and inside struct/union bodies.
  The expression is evaluated at `ffi.cdef` time with the normal constant
  rules; a false assertion raises with its message, and the declaration is
  otherwise erased;
* array sizes and enum values built from decimal, hexadecimal, octal and
  binary integer literals (with `u`/`l` suffixes), single-character C
  constants (plain or escaped, sign-extended through plain `char`), other
  enum constants, `sizeof(type)` and `sizeof("literal")` (adjacent string
  literals concatenate),
  `_Alignof`/`__alignof__`, `offsetof`/`__builtin_offsetof` with dotted
  and indexed member designators (for example `offsetof(S, i.b)` or
  `offsetof(S, a[1].x)`), parentheses, unary `+ - ~ !`, the binary
  arithmetic/shift/bitwise operators, comparisons, `&&`/`||`, and the
  conditional operator `?:` (with C precedence; only the selected branch
  is evaluated, so `1 ? 2 : 1/0` is valid).

`ffi.cdef` may be called with several strings.  Declarations must be
complete: function definitions are not accepted, and only the documented
preprocessor subset is available.

### Parser limitations (clear errors, never silent misparses)

* A small C preprocessor is implemented: object- and function-like
  `#define`/`#undef`, `#ifdef`/`#ifndef`/`#if`/`#elif`/`#else`/`#endif`,
  with object macros expanded outside strings/comments.  Function-like
  macros support named and variadic (`...`/`__VA_ARGS__`) parameters on
  one logical line; backslash-newline continuations are spliced before
  directives, comments and declarations are parsed.  Quoted
  `#include "path"` resolves relative to the including
  file first (falling back to the working directory), with depth/size
  limits; token pasting (`##`) and parameter stringification (`#`) are
  supported, and `#error` text is macro-expanded; angle includes use the
  same local resolution.  `#if`/`#elif` take integer constant expressions
  with `defined` (with or without parentheses), `! ~ + -`, `* / %`, `+ -`,
  shifts, comparisons, `& ^ |`, `&&` and `||`, and the conditional
  operator `?:`, including decimal/hexadecimal/octal/binary literals and
  character constants; an undefined identifier is zero, and division by
  zero, malformed literals and unbalanced parentheses are clear errors.
  `&&`/`||`/`?:` short-circuit, so an unchosen operand such as
  `1 ? 2 : 1/0` does not raise.  A bare `defined FOO` followed by the
  closing parenthesis of an enclosing expression is parsed as written.
  Integer operands follow
  C's `intmax_t`/`uintmax_t` rules: a hex/octal/binary literal above
  `INTmax_t` is unsigned, a mixed signed/unsigned expression compares,
  divides and shifts as unsigned, and an unsigned right shift is logical.
  `#elif` selects the first
  true branch, `#else` is taken only when no earlier branch was, and a
  skipped group is not parsed (only its conditional nesting is tracked).
  Compact `#if(expr)`/`#elif(expr)` and comments immediately after
  `#else`/`#endif` are accepted.  Non-pack `#pragma` directives are ignored
  like a C compiler treats diagnostic/optimisation hints;
  `#pragma pack(n/push/pop)` drives layout.
* `__attribute__((packed))`/`aligned(n)` before the struct tag, after the
  body, or on an individual field/bitfield (alone or combined) are
  supported; other attributes, `__declspec`, `_Atomic`, `_Complex`,
  `__int128` and inline asm are rejected.
* `long double` is rejected.  Only 4-byte `float` and 8-byte `double` are
  supported.
* `__attribute__((packed))`/`aligned(n)` and `#pragma pack(n)` (including
  `push`/`pop`) control layout and are field-accessible.  On x86-64 a
  packed **integer** struct with exactly one by-value argument and a scalar
  return can be called through a MEMORY-ABI stack thunk; a packed integer
  struct can also be returned from functions taking up to five scalar
  arguments through an sret thunk.  Small (1–16 byte), HFA and mixed
  by-value unions and large HFA/memory-class unions now work on arm64 and
  are exercised in macOS CI.  Packed aggregate arguments, returns and
  callbacks also work on arm64 through the generic libffi closure path
  (x86-64 keeps the custom packed thunks).  Packed aggregates that contain
  floating members are rejected by value with a layout error instead of
  crashing (LuaJIT accepts some of those shapes); pass them by pointer.  Darwin thread-local symbols are
  resolved through their TLV descriptor on both reads and writes.  The core FFI (cdef, cdata, scalar
  calls, varargs, callbacks without packed aggregates) is also exercised
  on macOS arm64 in CI; on x86-64 a callback taking one packed
  integer argument can return a scalar (including float) or another packed
  integer struct (integer registers shifted past the
  hidden return pointer).  Up to three packed integer arguments can be
  passed to a function returning a packed integer struct; the return uses
  an embedded sret buffer, so its size is not limited to one chunk.  Up to
  five packed arguments of at most sixteen bytes each can be combined with
  up to five scalar arguments; integer registers are shifted past the
  hidden sret pointer and packed values stay in stack slots.  On x86-64,
  packed-argument callbacks with scalar or void returns (including pointer
  and function-pointer results, and multiple packed arguments) can also be
  invoked directly from Lua; the callback's Lua receiver is called with the
  arguments unchanged, and an erroring pointer result becomes NULL.
  Other packed aggregate call shapes are rejected rather than
  mislaid.  Layout always
  follows the natural C ABI of the target.
* Fixed zero-length arrays (`T[0]`) are accepted as zero-sized arrays and
  struct members; `ffi.sizeof`/`ffi.new` report 0 and indexing is
  bounds-checked (LuaJIT's unchecked access at index 0 is not reproduced).
  Use `[?]`/`[]` for a variable-length type and pass the length to
  `ffi.new`/`ffi.sizeof`.
* A bare declaration of a named struct/union inside another struct only
  declares the tag; it does not create an anonymous member.  Tagless
  `struct { ... };` members do create anonymous members.
* Typedefs are resolved to their underlying type for identity and
  representation.  For example, `int64_t` prints as the underlying
  `long`/`long long` on the platform (`ctype<long>`), and
  `ffi.istype("size_t", ffi.new("unsigned long"))` is true.  This is a
  representation deviation from LuaJIT, not an ABI deviation.
  `ffi.istype` follows LuaJIT's compatibility rules: a struct/union type
  accepts a pointer to that type, pointers accept the same pointer type,
  and `void *` gets no special treatment.

Error messages carry the source name, line number, the reason, and the
offending token (for example
`ffi.cdef:1: expected ';' near 'foo'`).

## C type model and layout

Sizes and alignments are those of the host C compiler.  On x86-64 Linux:

| Type | Size | Align |
| --- | --- | --- |
| `char`, `_Bool` | 1 | 1 |
| `short` | 2 | 2 |
| `int`, `float`, enum | 4 | 4 |
| `long`, `long long`, `double`, pointer | 8 | 8 |

Struct layout uses natural C rules: each member is aligned to its own
alignment, the struct alignment is the maximum member alignment, and the
total size is rounded up to that alignment.  Unions overlay all members at
offset 0 and use the largest member size/alignment.  Anonymous members do
not change offsets; their members are found by recursive lookup.

Incomplete types (`struct Foo;`) are allowed, can be used behind pointers,
and are completed by a later `struct Foo { ... };` definition.  Sizes and
offsets of an incomplete type are errors until it is completed.
Struct/union definitions cannot be redefined in the same Lua state.

## cdata values

`ffi.new(ct, ...)` creates a cdata value:

* Scalars store their value in the cdata object; a missing initializer is
  zero.  `ffi.new("int")` is a `cdata<int>` zero.
* Arrays allocate their storage inline in the cdata object.  Fixed arrays
  use their declared length; `T[?]` requires the length as the first
  argument after the type.  Arrays can be initialized with a Lua table
  (0-based or 1-based numeric keys), with positional constructor arguments
  (`ffi.new("int[3]", 1, 2, 3)`), or with a string for 1-byte element
  types.  A single initializer is replicated across the whole array, as in
  LuaJIT.  All remaining bytes are zero.  Only scalar cdata (numeric,
  boolean or enum) can be that single broadcast initializer; a cdata array,
  struct, union, pointer or function value is rejected instead of being
  converted to its address and copied as an element.
* Structs and unions are zero-initialized and can be initialized from a
  table with named and/or positional fields, or from positional arguments;
  array/struct initializer tables read missing numeric keys through normal
  Lua indexing (`lua_geti`), including `__index`
  (`ffi.new("struct P", 1, 2)` fills the first two named fields; omitted
  fields are zero).  Nested aggregate members can be initialized with
  nested tables.  A union table initializer selects the first named member
  that is present (or the first member for a positional table); anonymous
  members participate in positional initialization, and named table fields
  work for the anonymous member's own fields.
* `ffi.new` of an incomplete type, `void`, or a function type is an error.
* The same type is accepted in place of the type string (`ffi.new(Pos, 1,
  2)`), and a cdata of an identical aggregate type can be copied as the
  initializer.  An aggregate lvalue initializes an object pointer of its
  own type or a `void *`, as in C and LuaJIT; numeric scalars are not
  pointers.  A Lua string initializes only a 1-byte character pointer
  (`char *`, `const char *`, signed/unsigned variants); `void *` and other
  pointer types reject it.  String arguments in calls still convert to
  `char *`/`void *` parameters.
* `ffi.cast` is more permissive than `ffi.new`: a Lua string may be cast
  to any pointer or function-pointer type, not only to `char *`/`void *`,
  matching LuaJIT.  As everywhere else, the cast does not anchor the
  string; keep it alive while the pointer is used.
* A type has one metatype: a second `ffi.metatype` call for the same
  struct/union raises even when it passes the original table again.

Storage is allocated in Lua full userdata with at least `max_align_t`
alignment and an extra 16-byte-aligned cdata header.  The cdata metatable
has a `__gc` metamethod, so `ffi.gc` works on every cdata.  References to
struct/union/array fields and array elements are non-owning cdata objects
that keep their owner alive through a user value; they remain valid as long
as the owner is reachable.

### Pointer lifetime and ownership

A cdata pointer stores only an address.  Assigning an owned array or struct
to a pointer field does **not** keep the owning cdata alive:

```lua
local s = ffi.new("struct S")
s.p = ffi.new("int[?]", 1000)   -- wrong: allocation is not retained
```

Once GC collects the temporary array, `s.p` is dangling.  Keep the owner in
a Lua variable (or another rooted cdata) for as long as the pointer is
reachable.  This is the same ownership rule as LuaJIT FFI; J4 traces do not
add hidden references.  The pointer-lifetime test in
`tests/ffi/24_pointer_lifetime.lua` exercises the retained case across a
forced GC.

### Field and array access

`cdata.field` retrieves a struct/union field (including through a pointer
to a struct, like C's `->`).  Scalar fields are converted to Lua values
(numbers, booleans, or 64-bit cdata); aggregate fields yield a reference
cdata.  `cdata.field = value` writes a field, converting with the C rules.
`ptr[i]` indexes a pointer or array; aggregate elements yield a reference,
scalars a value.  Owned arrays and variable-length arrays check bounds and
raise `ffi: array index N out of bounds`; pointer indexing cannot be
bounds-checked and is the caller's responsibility.

Pointer arithmetic is defined only for pointers to complete object types:
`p + n`, `n + p` and `p - n` scale by `sizeof(*p)`, while `p - q` returns a
Lua integer count of elements.  An array cdata decays to a pointer to its
first element for arithmetic and address comparison, as in C and LuaJIT:
`a + 1`, `1 + a` and `a - 1` produce a pointer of the element type, and
`a - a` / `a - p` / `p - a` return an element distance.  Equality between
an array and any pointer-like cdata compares addresses; two distinct array
objects stay distinct, and an array never compares equal to `nil` or a
number.  Ordering (`<`, `<=`) of arrays and object pointers requires
compatible base types, and mixing arrays with function pointers raises.
Function pointers compare by address only against other function pointers.
As in C and LuaJIT, `void *` and pointers to
incomplete structs/unions have no element size and are rejected rather than
treated as byte pointers.  `p - q` also requires compatible base types:
same-size integer types (including enums) are compatible, but pointers to
different struct tags, different element widths, struct/union mixes and
function pointers raise.  A floating Lua offset is truncated towards zero;
NaN, infinite and out-of-range offsets behave as zero, matching LuaJIT's
observable results.

Out-of-bounds writes on owned arrays, `ffi.string`, `ffi.copy`, and
`ffi.fill` are rejected, including for fixed-size character arrays.  This
is intentionally stricter (safer) than LuaJIT for array-backed objects.

A narrow VM fast path handles successful scalar reads from a cdata array
or pointer with an integer key, skipping the `__index` C call.  It covers
`_Bool`, enum, 1/2/4-byte integer and 4/8-byte float elements; 8-byte
integers, aggregates, NULL/out-of-bounds indexes, metatypes, callback
cdata and non-cdata userdata fall back to the regular path, so the
observable values and error messages are unchanged.  On the 1M-element
microbenchmark an interpreted integer/double read loop drops from ~120 ms
to ~25/21 ms; a `luatorch` `tensor:iter`/`totable` check drops from ~293 ms
to ~182/184 ms, while simple J2-compiled loop reads stay at ~1.7 ns.

The symmetric write path accepts Lua booleans and numbers for the same
scalar element types.  Cdata scalars, strings, `nil`, 8-byte elements,
aggregates, metatypes and non-cdata userdata keep the regular conversion
and error path.  Interpreted 1M-element integer/double write loops drop
from ~131/127 ms to ~26/25 ms.

The same read/write hooks handle direct numeric struct/union fields and
fields through a pointer-to-struct when the field is a non-bitfield
`_Bool`, enum, 1/2/4-byte integer or 4/8-byte float.  Bitfields, 8-byte
fields, aggregate fields, missing members, metatypes and non-cdata
userdata keep the regular field path.  On a two-field struct an
interpreted 1M-iteration read/write loop drops from ~221/251 ms to
~57/55 ms (3.9x/4.6x).

Each struct keeps a one-entry cache of the last direct, non-bitfield field
name (an interned `TString` pointer), offset and type; adding a field
invalidates it.  Repeated `s.x` access avoids the field-name scan and
takes the two-field interpreted loop from ~60/63 ms to ~51/53 ms for
read/write (~15%), on top of the earlier field path.  Nested/anonymous
fields and cache-thrashing alternating names remain correct and simply
re-scan.

When `type` is the base builtin at FFI install time, it is **not**
replaced: `luaB_type` itself asks a narrow FFI hook whether a userdata is
cdata.  This removes the wrapper and its `lua_call` entirely; a
non-builtin `type` override present before FFI still gets the wrapper, and
a later replacement of the global takes over completely.  On 1M calls
`type` is ~40.8 ms, down from ~49.7 ms with the wrapper.

`tonumber` remains a wrapper: its builtin one-argument path was slower
than the wrapper's direct number/string fast path in measurement.  It
handles one-argument numbers and strings with `lua_stringtonumber`; base/
extra arguments, numeric cdata and non-builtin overrides keep the original
path.  On 1M calls it is ~38 ms for numbers and ~46 ms for strings; a
luatorch `tensor:iter`/`totable` check is ~134/138 ms.

The `string.format` wrapper also calls the builtin formatter directly when
`string.format` is still the base function, after any cdata rewrite.  This
removes the `lua_call`/registry round trip and makes argument errors name
`format` instead of `?`, matching stock Lua.  The 50,000-call gate
benchmark drops from ~35.2 ms to ~30.7 ms; cdata `%d`/`%s`/`%q` rewriting
and non-builtin overrides are unchanged.

### scalars, pointers, int64 and comparison semantics

C conversions follow C truncation/width rules: `ffi.new("uint8_t", 300)`
stores 44, `ffi.new("int", 3.9)` stores 3, and `ffi.cast("uint8_t", -1)`
is 255.  An enum uses the C underlying signedness, as in C23/GCC
and LuaJIT: an enum with a negative enumerator is signed, while an enum whose
enumerators are all non-negative is unsigned.  A signed enum holding -1
prints and converts as -1; an unsigned enum holding 0xffffffff converts as
4294967295.  `tonumber`, casts, arithmetic, comparisons, struct enum fields
and array elements all use the same rule.  The J2/J4 cdata array intrinsics
sign-extend signed enums and zero-extend unsigned ones, and their stores
convert with the same rule.  Conversion to `_Bool` is the C
scalar rule, not a truncation:
every non-zero scalar (including a fractional, infinite or NaN float, and a
non-NULL pointer) becomes 1, and zero or a NULL pointer becomes 0.  `_Bool`
bitfields store and read only the canonical 0/1 form.  Integer cdata objects
returned by `ffi.new`/`ffi.cast` are cdata, not Lua numbers.

Integer arithmetic on cdata follows LuaJIT's 64-bit promotion: the result
is `int64_t` cdata unless one operand is an unsigned 64-bit cdata, in which
case it is `uint64_t` cdata.  `+ - * / %` and unary `-` wrap in 64 bits;
division/modulo by zero and `INT64_MIN / -1` follow LuaJIT's sentinel
behavior.  Comparisons use the same promotion rules.

Bitwise and shift operators (`&`, `|`, `~`, `<<`, `>>`, unary `~`) and
`//`/`^` are supported with LuaJIT semantics: 64-bit two's-complement
results, `int64_t` unless an unsigned 64-bit operand applies (`& | ~ ^`
promote if either operand is unsigned; shifts follow the left operand),
shift counts masked to six bits, logical right shifts, integer powers
(with `x^-n` following LuaJIT's 0/±1 rules, including the `INT64_MAX`
sentinel for `0^-n`), and C-truncating `//`.
Pointer operands are rejected rather than reinterpreted.

`tonumber(cdata)` is supported for numeric cdata through a wrapper around
the global `tonumber` (the original function is saved and used for all
non-cdata values).  `tostring` produces LuaJIT-style output: `ctype<int>`
for CType objects, `cdata<int *>: 0x...`/`NULL` for pointers,
`cdata<struct Foo>: 0x...` for aggregates, `42LL`/`42ULL` for 64-bit
integers, and `cdata<enum E>: 42` for enums.  A metatype `__tostring` is
used for its struct type.

`ffi.NULL` is `nil`, matching LuaJIT.  In addition, any NULL pointer or
function-pointer cdata compares equal to `nil`:
`ffi.cast("int *", 0) == nil` is true.  Zero scalars, zero floats, and
arrays do not compare equal to `nil`.  Ordering comparisons with `nil`
remain errors, as in LuaJIT.  cdata numbers can also be compared directly
with Lua numbers (`ffi.new("int64_t", 5) == 5`, `< 6`, etc.); the Lua
number is converted with the same 64-bit rules, including LuaJIT's
truncation of a fractional value in this context.

### strings and memory helpers

`ffi.string(ptr [, len])` accepts a `char *`/`void *` pointer or a 1-byte
element array.  Without `len` it reads up to a NUL, bounded by the known
array size when the object is an owned array.  For pointers the caller is
responsible for NUL termination.  With `len`, the length is checked
against known array bounds.

`ffi.copy(dst, src [, len])` accepts pointer/array cdata for both sides,
and a Lua string as `src`.  Omitting `len` when `src` is a Lua string
copies `#src + 1` bytes (including the NUL), matching LuaJIT; an explicit
length of `#src + 1` is also accepted.  Copies use `memmove` semantics.
The source is validated even when `len` is zero: only a pointer/array cdata
or `nil` (a NULL source) is accepted, so numbers, tables and scalar cdata
raise instead of being silently ignored.  `ffi.fill(dst, len [, c])` fills
`len` bytes with the low 8 bits of `c`.

Converted Lua strings are not anchored by the cdata.  When a string is
cast/assigned to a `char *`, keep the Lua string alive for as long as the
pointer is used.

### bulk array access (Luar extension)

`ffi.array_totable(a [, count [, offset [, step]]])` and
`ffi.array_iter(a [, count [, offset [, step]]])` read a cdata array or
pointer in one C pass, starting at the zero-based `offset` (default 0, or
the last element when `step` is negative).
All five bulk APIs accept any non-zero `step` (default 1), including
negative strides for reverse materialisation and iteration.  A negative
step with an omitted offset starts at the last element; pointers require an
explicit offset and count.  `count` defaults to the number of strided
elements remaining in the array (or before the offset for a negative
stride).  J4 traces read the signed stride
from the iterator state, so reverse strided loops are traced as well.  `a` must be
an owned cdata array (fixed or VLA) or a pointer:

* an array defaults to the remaining length after `offset`; an explicit
  `count` plus `offset` must not exceed the array;
* a pointer requires an explicit `count`; the caller owns the pointed
  memory and must keep it alive for the duration;
* `_Bool`, enum, 1/2/4-byte integer and 4/8-byte float elements convert to
  the same Lua values as a normal FFI element read.  An 8-byte integer
  element keeps the cdata-scalar result.  `array_totable`, `array_iter`
  and `array_values` yield struct/union and fixed-array elements as cdata
  references into the source array (each reference keeps the source alive)
  and pointer elements as pointer cdata values (NULL included), including
  callable function pointers.  The numeric APIs reject aggregates and
  pointers.

`array_totable` returns a table indexed from 1; with `step`, element `i`
reads source index `offset + (i - 1) * step`.  A zero or negative step and
out-of-range strides are rejected.  `array_iter` returns a
closure for a generic `for`, yielding a 1-based index and the value;
`array_values` is the value-only form for the common `for v in ...` loop:

```lua
local a = ffi.new("float[?]", n)
for i, v in ffi.array_iter(a) do total = total + v end
for v in ffi.array_values(a) do total = total + v end
local t = ffi.array_totable(a)
```

`array_values` accepts the same array/pointer, optional count, offset and
step, applies the same element conversions and keeps the source alive; it returns one
value per iteration, so a `false` element does not stop the loop (only the
end of the range does).

`array_fill(a, src [, count [, dst_offset [, src_offset [, dst_step [, src_step]]]]])`
is the
write-side counterpart: it copies `count` values from a Lua table, a Lua
string, another numeric cdata array, or repeats a Lua number/boolean or
cdata scalar into array or pointer `a`; a `nil` source zero-fills the
element bytes.  It starts at the zero-based `dst_offset` (default 0) and
reads `src` from the zero-based `src_offset` (default 0; table
indexes start at 1).  String sources are copied bytewise and require a
1-byte integer destination; the default `count` copies the string bytes
without its terminator, while an explicit count may include the trailing
NUL (`count = #s + 1`).  A repeated source defaults to the remaining
destination length and requires an explicit `count` for a pointer.  Table values are read through normal Lua indexing; a table with `__index`
and an explicit `count` does not consult `__len` or require a raw sequence
length, so lazy tables can be copied without a length probe.  With no
`count`, an `__index` table with no `__len` and raw length zero fills the
destination range; an explicit `__len` (even zero) is authoritative, and a
pointer still requires an explicit `count`.  The per-element lookup always uses the integer
fast path.  Values are converted into
a temporary buffer first, so a bad element leaves the destination untouched; they use the normal FFI assignment
conversions, including cdata scalars and aggregate tables/strings for
struct and nested-array elements.  Identical scalar or exact-CType aggregate/pointer elements are
copied with `memmove`; other numeric scalar cdata elements are converted
element by element with the same assignment rules (so `int32_t[]` can fill
`double[]` and vice versa).  A different struct, union, array or pointer
CType is rejected even when the element sizes match; object pointers and
`void *` remain interchangeable, matching C assignment.
`src_offset` applies to table, string and cdata-array sources; repeated
scalars and a `nil` zero-fill reject a non-zero source offset.  A repeated
zero/false scalar (including a zero cdata scalar and an all-zero
struct/union cdata) uses `memset`; other scalars are converted once and the
element pattern is doubled in place, so filling is logarithmic in the
element count; a single scalar/pointer element (including one from a table)
is written directly, and a one-element aggregate table value is read once:
an exact-CType cdata is copied directly, otherwise it is converted through
a one-element temporary buffer.  A scalar aggregate cdata source of the
exact CType is copied directly.  `count`
defaults to the table or bounded source length; the destination range must
fit the array, and a NULL pointer or an unconvertible value raises an
error; a zero-length fill (including an empty table source) skips source
type/range/offset and NULL checks (only the destination offset is bounded)
and returns `a` unchanged.  A signed `dst_step` (default 1) writes
element `i` at `dst_offset + i * dst_step`.  A non-unit step defaults
`count` to the number of strided destination slots for repeated/nil/scalar
sources, or to the source length for string/table/cdata sources; pointers
still require an explicit count.  Negative steps with an omitted offset
start at the last element, and all source kinds use the same atomic
conversion rules.  A signed `src_step` (default 1) reads table/string/
cdata-array source element `i` at `src_offset + i * src_step`; the default
count is the strided source capacity, while pointer sources still require
an explicit count.  A negative source step with an omitted `src_offset`
starts at the last source element (pointers and lazy tables without `__len`
require an explicit offset).
A source step is rejected for repeated scalar or `nil` sources.
Strided cdata-array sources follow the same numeric scalar conversions as
contiguous fills (integer/float/boolean); aggregate and pointer sources
still require an identical CType.  Float-to-integer conversions outside the
destination range (including NaN) produce zero instead of relying on an
undefined C cast.  Integer-to-integer scalar conversions truncate to the
destination width and sign-extend signed destinations deterministically.
The same bounded rules apply to repeated cdata scalar sources and to
cdata scalar values read from table sources.  Repeated cdata scalar
sources also work with a destination step, using the strided destination
capacity as the default count.  The call returns `a`:

```lua
local a = ffi.new("double[4]")
ffi.array_fill(a, {1.5, 2.5, 3.5}, 2, 1)   -- a[1], a[2]
local src = ffi.new("double[2]", {4.5, 5.5})
ffi.array_fill(a, src, 2, 0)               -- a[0], a[1]
ffi.array_fill(a, {9, 8, 7}, 1, 3, 1)      -- a[3] = 8
local s = ffi.new("char[4]")
ffi.array_fill(s, "abc")                    -- NUL stays in the tail
ffi.array_fill(a, 0.0)                      -- zero every element
ffi.array_fill(a, true, 2, 1)               -- a[1], a[2] = true
```

`array_string(a [, count [, offset [, step]]])` extracts a Lua string from
an array or pointer of 1-byte integers, starting at the zero-based `offset`.
It uses an explicit length (so embedded NULs are preserved and no
terminator is appended); `count` defaults to the remaining strided array
length, while a pointer requires it.  A signed `step` samples every Nth
byte; a negative step with an omitted offset starts at the last element.
Other element types are rejected.

```lua
local s = ffi.new("char[8]", "abc")
ffi.array_string(s, 3)        -- "abc"
ffi.array_string(s, 2, 1)     -- "bc"
```

`array_cstring(a [, max [, offset [, step]]])` is the NUL-terminated
variant of `array_string`: it returns the strided bytes before the first NUL
within the bounded range (or the whole range when no NUL is present).  A pointer
requires `max`; arrays default to the remaining length, so extraction
never scans past the array.

```lua
local s = ffi.new("char[8]", "abc")
ffi.array_cstring(s)          -- "abc"
ffi.array_cstring(s, 2, 1)    -- "bc"
```

`array_numbers` is the numeric value-only form: it accepts the same
arrays/pointers, counts, offsets and steps but converts every scalar numeric element to a
Lua number, including 8-byte integers.  `array_number_table` is its
materialising counterpart: it returns a table indexed from 1 in one C
pass (accepting `offset`/`step` like `array_totable`), using the same
number conversion (and the same `_Bool` rejection).  A signed `int64_t` always fits a
Lua integer; an unsigned `uint64_t` above `math.maxinteger` becomes a
Lua float, matching `tonumber`.  `_Bool` elements are rejected because
`tonumber(boolean)` is nil.  On 1M `int64_t` elements `array_numbers`
sums in ~9 ms, versus ~463 ms for `array_values` plus a `tonumber` per
element; `array_number_table` builds the 1M table in ~9.2 ms.

The interpreter recognizes generic-for calls of these two closures in
`OP_TFORCALL` and advances their state directly, bypassing `luaD_call` and
the Lua stack conversion for scalar elements.  The VM inlines the state
read for bool, enum and 1/2/4-byte integer and float/double elements,
including the index-only form (and int64 index-only, which needs no cdata);
`array_numbers` also inlines int64/uint64 values by producing a Lua number.
The generic path remains for `array_values`/`array_iter` int64 values and
for a call/return debug hook.  On 1M elements float32 `array_values`/`array_iter`
are ~9.3/9.4 ms, int32 index-only ~7.3 ms and int32 index+value ~11.3 ms.
This is not a general TFOR trace: other iterators, int64 values and active
debug hooks still use `luaD_call`; manual iteration and all result-slot/
variable-count semantics are unchanged.

The same path also serves the one-variable `for i in ffi.array_iter(a)`
form, where only the index is consumed: 1M int32 iterations drop from
~30.4 to ~8.2 ms.  With two variables the value is loaded as before
(~10.5 ms for float32).

For a plain numeric loop over an array, direct indexing remains faster
because J2 compiles the loop; the bulk helpers target iterator/`totable`
patterns and data materialisation.  The iterator keeps its entire state in
one userdata upvalue rather than eight separate upvalues: a 1M-element
float32 sum is ~19.7 ms (~20 ns/element), down from ~36.1 ms, while
`array_totable` is unchanged at ~5.7 ms for a 1M table.

### finalizers and metatypes

`ffi.gc(cdata, finalizer)` attaches a finalizer and returns the cdata.
The finalizer may be a Lua function or a C function cdata (for example
`ffi.gc(ffi.C.malloc(n), ffi.C.free)`); it is called with the cdata as its
only argument and errors from Lua finalizers are ignored.  Passing `nil`
removes the finalizer.  A C finalizer is invoked through the normal FFI
call path; it must be a fixed-argument function cdata.

`ffi.metatype(ct, metatable)` applies a metatable to one struct/union type
and returns the type object.  A type can only have one metatype; trying to
replace it raises "cannot change a protected metatable".  The supported
metatype metamethods are:

* `__new`: called when the CType object itself is called (`ct(...)`).
  It receives the type object followed by the call arguments, and all of
  its results become the call's results.  `ffi.new`/`ffi.cast` keep the
  built-in constructor and do not dispatch it.
* `__index` (table or function): fallback for missing fields;
* `__newindex` (table or function): fallback for missing-field writes;
* `__tostring`: used by `tostring`;
* `__call`: makes a struct cdata callable;
* `__eq`, `__lt`, `__le`: replace the built-in comparison for struct/union
  cdata; a handler on either operand is used, as in LuaJIT.  The handler is
  also called when both operands are the same cdata object; `rawequal()`
  stays a raw identity test.
* `__len`: supplies the result of `#cdata` for a struct/union value;
* `__pairs`: supplies the iterator used by `pairs(cdata)`;
* `__add`, `__sub`, `__mul`, `__div`, `__idiv`, `__mod`, `__pow`, `__band`,
  `__bor`, `__bxor`, `__shl`, `__shr`: binary arithmetic and bitwise
  handlers for struct/union cdata.  The left operand's handler is tried
  first, then the right operand's, as with Lua's ordinary metamethods, so a
  handler also runs for `cdata + number` and `number + cdata`.
* `__unm`, `__bnot`: unary handlers, called with the VM's usual duplicated
  operand pair.
* `__concat`: concatenation with a struct/union cdata on either side.
* `__gc`: the default finalizer for a struct/union value.  An explicit
  `ffi.gc(x, f)` replaces it, and `ffi.gc(x, nil)` suppresses it, matching
  LuaJIT.  Errors raised by the finalizer are ignored.

The unary `__tostring`, `__len` and `__pairs` handlers also apply when the
cdata is a pointer to the struct/union type, matching LuaJIT.  `__index`,
`__newindex`, `__call` and the arithmetic/comparison handlers already do.
Lua 5.5 has no `__ipairs` metamethod, so `ipairs()` on a cdata value follows
the normal indexing rules instead of LuaJIT's legacy `__ipairs` hook.

Real struct fields always take priority over `__index`/`__newindex`.
Numeric cdata keeps its FFI arithmetic, comparison and pointer-ordering
semantics; the metatype overrides apply only to struct/union cdata and
pointers to them.

## Calling C

`ffi.C` is the default namespace (`dlsym` with `RTLD_DEFAULT`).
`ffi.load(name [, global])` opens a shared library; `ffi.load()` returns
the default namespace.  On Linux, names without a slash are tried as given
for dotted names and as `lib<name>.so` otherwise, including GNU ld script
resolution (so `ffi.load("c")` resolves libc correctly).  Loaded namespaces
keep their `dlopen` handle open until the namespace and all cdata symbols
derived from it are collected; the default namespace is never closed.

**Declarations are required.**  A symbol must first be declared with
`ffi.cdef`; otherwise `ffi.C.foo` raises "missing declaration for symbol
'foo'".  This matches LuaJIT's declared-symbol model.  Enum constants
declared in `ffi.cdef` are accessible as `ffi.C.NAME` (Lua integers).
Function symbols return function cdata; data symbols return a value or a
reference to the symbol's storage.

Calls support:

* any fixed number of arguments with integer types (including
  `int64_t`/`uint64_t`), `_Bool`/`bool`, `float`, `double`, pointers,
  enums, function pointers, and arrays (decayed to a pointer);
* Lua strings for `char *`/`void *` parameters and struct fields;
* structs and unions passed by pointer, including the LuaJIT convenience of
  passing an aggregate cdata where a pointer to the exact same aggregate
  type is expected;
* unions up to 16 bytes of any size (scalars, arrays and nested structs
  included) and structs containing them by value; the union is classified
  per eightbyte (SSE/INTEGER, with mixed members merging to INTEGER) and
  mapped to libffi double/integer fields, using alignment-sized fields for
  odd sizes.  Larger unions use the memory ABI when their size is a
  multiple of a 1/2/4/8-byte alignment, with offsets/size validated for
  struct members;
* struct return/argument by value when the layout is representable by
  libffi and verified byte-for-byte against libffi's computed offsets.
  Fixed array members (including arrays of structs), all unions up to 16
  bytes (up to 1M alignment-sized fields / up to 8 MiB), larger memory-class
  unions and bitfield structs are supported; arrays themselves are rejected
  by value;
* cdata function pointers (`ffi.C.fn`, `ffi.cast("int (*)(int)", ...)`,
  function-pointer fields/returns) are callable with the normal argument
  conversion rules;
* variadic prototypes (`...`): the declared fixed parameters are converted
  as above and each remaining argument is passed with the default
  conversions described next.  `ffi_prep_cif_var` is used so the platform
  variadic ABI (including the x86-64 `AL` register count) is correct.

Integer results up to 32 bits and enums are returned as Lua integers;
`int64_t`/`uint64_t` results are cdata; `float`/`double` are Lua numbers;
pointers and aggregates are cdata; `_Bool` returns a Lua boolean; `void`
returns no values.  `ffi.errno` is preserved across the libffi call
machinery, so the callee's errno can be read afterwards.

### Variadic argument conversions

A variadic call requires at least the fixed parameters of the prototype
(calling it with fewer is an error), and a prototype with no fixed
parameter before `...` is rejected (ISO C does not permit it, and libffi
requires one fixed parameter).  The fixed part uses the declared parameter
types, including structs by value, enums, `bool` and 64-bit integers.
Each argument in the `...` part is converted independently:

| Lua value / cdata | Passed to the callee as |
| --- | --- |
| Lua integer that fits in `int` | `int` |
| any other Lua integer | `long long` |
| Lua float | `double` |
| Lua string | `const char *` (anchored until the call returns) |
| Lua boolean | `int` (0 or 1) |
| `nil` | `void *` NULL |
| light userdata | `void *` |
| cdata integer, 4 or 8 bytes | declared signed/unsigned C type |
| cdata integer smaller than `int` | `int` (C default promotion) |
| cdata enum | `int` |
| cdata `bool` | `int` (0 or 1) |
| cdata `float` | `double` (C default promotion) |
| cdata `double` | `double` |
| cdata pointer/function | pointer of its declared type |
| cdata array | pointer to its first element |
| cdata struct/union | error: aggregate varargs are not portable |
| any other value | error: cannot pass as a variadic argument |

The C default argument promotions are applied where the ABI requires them
(small integers and `float`); libffi additionally rejects unpromoted
variadic types.  Use `ffi.new`/`ffi.cast` to force an exact integer width.
The variadic part is not type-checked against the callee's `va_arg` or
`printf` expectations, so a mismatch is undefined behavior, as in C.

Call features:

* C function pointers (including pointers returned by other C functions)
  can be passed and called normally; calling a NULL function pointer raises
  `ffi: attempt to call a NULL function pointer`.
* `ffi.callback(ctype, lua_function)` creates a callable cdata function
  pointer backed by a libffi closure.  The function type must be
  non-variadic.  A callback may return a struct or a small scalar union by
  value when the Lua function returns a cdata of the same kind and size;
  array returns are rejected, and an incompatible aggregate result zeroes
  the return and sets `ffi.callback_error()`.  Arguments are converted
  with the normal read rules; pointer/aggregate arguments are references
  valid for the duration of the callback (do not retain them after it
  returns).  If the Lua function raises, the C caller receives a zero
  return and the message is available from `ffi.callback_error()` (a Luar
  extension that clears the stored message).  If the Lua receiver calls
  `ffi.errno(n)`, the surrounding C caller observes that value.  Callbacks
  are freed by the GC;
  a C library that keeps a pointer after the cdata is collected has the
  usual use-after-free caveat.  C-invoked callbacks run on the Lua thread
  that made the C call, including coroutines; callbacks must still be
  invoked from the Lua state that created them.  `cb:set(new_function)` swaps the Lua receiver
  without reallocating the closure; `cb:free()` retires it early: later Lua
  `set`/use reports "already freed", while a C caller that kept the function
  pointer reaches a zero-returning tombstone until the cdata is collected.
* **Unyieldy unions** (>1M alignment-sized fields / up to 8 MiB); they are
  rejected before allocating an impractical libffi type.
* **C global variables** are best-effort: ordinary and `__thread`/
  `_Thread_local` data symbols can be read/written through `ffi.C` for the
  current thread; complex relocations and cross-thread access are not
  handled.

## Performance

Fixed scalar signatures cache their libffi `ffi_cif` on the function type,
and calls with up to eight arguments keep the argument arrays on the stack,
so a call does not pay allocator round-trips.  `bench/bench.lua` measures the
same libc `int abs(int)` call in two forms (`j4/ffi_c_call_hoisted` and
`j4/ffi_c_call_lookup`); best of five samples of 100k calls on this machine:

| form | J4 off | J4 on |
| --- | --- | --- |
| hoisted `local abs = ffi.C.abs; abs(-3)` | ~73 ns/call | ~35 ns/call |
| `ffi.C.abs(-3)` inside the loop | ~130 ns/call | ~135 ns/call |
| alternating two symbols in the loop | ~205 ns/call | ~215 ns/call |
| native LuaJIT interpreter, hoisted | ~100 ns/call | - |
| native LuaJIT with its JIT | - | ~3 ns/call |

J4 records the hoisted call into a native loop.  On x86-64 the interpreter
also calls common scalar prototypes (0-3 integer, double or pointer
arguments, scalar return, including `memset`/`strncpy`/`read`/`write`, mixed
`double`+`int`, `float` (`sqrtf`/`fabsf`) and string-parsing
(`strtod`/`strtol`/`strtoll`) forms) directly instead of entering libffi, with Lua
strings and character-like pointers passed without the generic conversion;
aggregates, variadics, mixed shapes and other ABIs keep the libffi path.  Each library
caches up to four resolved function symbols, so repeated `ffi.C.NAME` reads
(including alternating hot symbols) skip the declaration-table walk.  The
lookup itself is still not traced, so hot FFI loops should hoist the symbol:

```lua
local abs = ffi.C.abs          -- once
for i = 1, n do total = total + abs(delta[i]) end
```

The gap against LuaJIT-compiled code is JIT inlining of C calls (ADR 0002 and
the T3 milestone), not the call stub.  Struct-by-value and variadic calls take
the generic libffi path and are slower than the scalar table above.

## Intentional deviations from LuaJIT

* Lua 5.5 has no native cdata type.  cdata is implemented as full userdata;
  when the FFI module loads, the global `type()` is wrapped (the original
  is saved) so that `type(cdata) == "cdata"` and `type(ctype) == "cdata"`.
  `tonumber()` is wrapped similarly.  Other userdata and all non-FFI values
  keep stock Lua 5.5 behavior.  If an application replaces `type` or
  `tonumber` *after* loading the FFI, that replacement wins.
* The Lua VM has two small `/* LUAR */` patches in `src/lvm.c` to implement
  LuaJIT's cdata↔number/NULL equality and the compiler's `EQI`/`EQK`
  equality fast paths.  They are enabled by the `LUAR_FFI_HOOKS` build
  flag, which `src/Makefile` defines in both FFI and non-FFI builds, and
  are gated by a reserved integer marker in the cdata metatable.  With no
  FFI module loaded the marker never exists, so the hooks are inert and
  ordinary userdata semantics are unchanged.  Without these patches Lua
  5.5 would never call `__eq` for `userdata == number`/`nil`, making the
  required LuaJIT behavior impossible.  Comparison ordering is handled by
  the normal `__lt`/`__le` metamethods.
* `string.format` is wrapped when the FFI loads: integer cdata formats with
  `%d %i %u %o %x %X`, and `%s`/`%q` use cdata `tostring` for every cdata
  kind, including pointers, arrays, aggregates and CType objects.  Float
  cdata is rejected by numeric conversions, matching LuaJIT.  Non-cdata
  values keep stock Lua 5.5 behavior.
* Typedef names are not preserved in type representations; see above.
* `ffi.string`, `ffi.copy`, and `ffi.fill` perform stricter bounds checks
  for owned arrays than LuaJIT.
* Pointer arithmetic on `void *` and incomplete object types is rejected,
  `p - q` returns a Lua integer and rejects incompatible base types, and
  floating offsets truncate as in LuaJIT.
* Only the metatype metamethods listed above are dispatched.
* Variadic default conversions differ from LuaJIT in two places.  LuaJIT
  passes every Lua number as `double`, while Luar passes an integer Lua
  number as `int`/`long long` (so `printf("%d", 42)` works) and only a
  non-integer Lua number as `double`.  LuaJIT also passes struct/union
  cdata as pointers, while Luar rejects aggregate varargs with a clear
  error because passing them by value is not portable.  Use
  `ffi.new`/`ffi.cast` to force a particular C type.
* `__thread`/`_Thread_local` globals resolve through `dlsym` for the
  calling thread; Luar does not create or migrate threads, and another C
  thread sees its own instance.
* Bitfields are supported for integer, enum and `_Bool` fields in structs
  with GCC/x86-64 bit-granular packing, including mixed base types and
  fields crossing byte boundaries.  A read has the same Lua-visible type as
  an ordinary field of the declared base type: `_Bool` yields a boolean,
  an 8-byte integer yields cdata (so an unsigned all-ones field is
  `18446744073709551615`, not the Lua integer -1), and narrower integers
  and enums yield Lua numbers.  A full-width 64-bit field that starts
  at a non-zero bit offset spans nine bytes and is loaded/stored without
  reading or writing past its storage.  Unnamed padding bitfields and unnamed
  zero-width alignment fields are supported (the zero-width type affects
  the next offset but not the struct alignment, as in GCC).  Union
  bitfields share offset zero and can be read, written and passed by
  value.  A packed union of bitfields occupies only the bytes needed for
  its widest field (for example `{ unsigned a:3; unsigned int b:17; }` is
  3 bytes, not 4), matching GCC.  Struct bitfield storage runs are grouped
  into synthetic integer
  fields for by-value passing, so bitfield structs work too.  `long double`, complex numbers and vectors are not implemented.  `ffi.callback`
  supports non-variadic types, including struct and scalar-union by-value
  returns when the callback returns a matching cdata; array/large aggregate
  returns fail clearly.  None are silently emulated.
* The implementation is little-endian-load based and has only been tested
  on Linux/x86-64.  It reports ABI facts (`ffi.os`/`ffi.arch`/`ffi.abi`)
  for the host it is built on; other targets need their own testing.

## Tests

The suite lives in `tests/ffi/` and is run by the normal test runner:

```sh
make clean && make WITH_FFI=1
./src/luar -e 'local ffi=require"ffi"; print(ffi.sizeof("int"))'
./src/luar tests/run.lua ffi
make WITH_FFI=0 && make test
```

The tests are deterministic and use only libc plus a tiny C helper
(`tests/ffi/helper.c`) that is compiled at test time into the gitignored
`tests/tmp/` directory.  The helper supplies layout probes, struct-by-value
entry points, a qsort wrapper with a C comparator, enum/bool/64-bit call
probes, and variadic probes.  Coverage includes:

* `ffi.cdef` success and error cases, including offending-token messages;
* object- and function-like (including variadic) cdef macros,
  conditionals, persistence, `#undef`, nested argument lists, token
  pasting/stringification, quoted includes with include guards, expanded
  `#error`, local angle includes and rejection of complex directives;
* sizes, alignments, and offsets compared against the C compiler's
  `sizeof`/`offsetof`;
* `ffi.new` scalars, arrays (fixed and VLA), structs, unions, anonymous
  members, tables/strings/positional initializers, and zeroing;
* field/array access, aggregate references and bounds checks;
* pointer casts/arithmetic/comparisons, int64/uint64 wrapping and
  comparisons, `tonumber`, and `tostring` formats;
* `ffi.string`, `ffi.copy` (including the 2-argument string form),
  `ffi.fill`, and their bounds errors;
* bitfield layout (mixed bases, byte-crossing fields, union bitfields,
  packed structs,
  signed extraction,
  masking),
  get/set, positional/named initializers and by-value rejection;
* `ffi.callback` (`cb:set`/`cb:free`, qsort via a real C comparator,
  struct-by-value arguments,
  direct calls, errors, GC lifetime) and `ffi.callback_error`;
* `ffi.metatype` constructors,
  `__index`/`__newindex`/`__tostring`/`__call`/`__eq`/`__lt`/`__le`/`__len`,
  protected metatables, and `ffi.gc` with Lua and C finalizers;
* libc calls (`strlen`, `strcmp`, `memset`, `memcpy`, `abs`, `labs`,
  `malloc`/`free`, `strerror`, `getpid`, `chdir`, `div`) and `errno`;
* `ffi.load` (including `"c"`), `ffi.C`, missing declarations, wrong
  arity, and callback rejection;
* struct-by-value arguments and returns, nested structs, fixed array
  members, small scalar unions and structs containing them, pointer fields,
  qsort via a C comparator, and enum/bool/64-bit call paths;
* variadic calls through libc (`snprintf`, `printf`): mixed fixed and
  variadic arguments, integer widths, floats, runtime-built strings,
  booleans, `nil`, cdata scalars/pointers/arrays, fixed struct/enum/bool/
  64-bit arguments, aggregate rejection, two consecutive calls, and
  `ffi.C`/`ffi.load` parity;
* bulk `ffi.array_totable`/`ffi.array_iter`: fixed and VLA arrays,
  pointer+count, prefixes and empty runs, bool/enum/int64 elements, source
  lifetime across a collection, and the error paths.

## Known crash/edge cases

Like every FFI, arbitrary pointer arithmetic, integer-to-pointer casts,
and passing NULL to a C function that does not accept it are unchecked and
can crash the process.  Such operations are the caller's responsibility.
Examples to avoid: indexing `ffi.cast("int *", 0)`, calling a C function
that dereferences a NULL pointer, and freeing memory through `ffi.C.free`
while another cdata still points into it.  Variadic arguments are likewise
unchecked: passing a value whose promoted type does not match the callee's
`va_arg` type or format specifier is undefined behavior.

## J4 native C-call matrix

J4 can execute these C calls without creating a Lua CALL frame; every form
is behind `jit.opt.start("ir=1")` and still has interpreter fallbacks.

| Signature | IR op | Example |
| --- | --- | --- |
| `int(void)` | `CCALL0I` | `getpid()` |
| `double(void)` | `CCALL0D` | `double_ret()` |
| `int(int)` | `CCALL1I` | `abs(i)` |
| `double(int)` | `CCALL1DI` | `sqrt(i)` |
| `double(double)` | `CCALL1DD` | `fabs(x)`, `fabs(a[i])` |
| `float(float)` | `CCALL1FF` | `sqrtf(x)` |
| `int(int,int)` | `CCALL2II` | `kill(pid, 0)` |
| `double(double,double)` | `CCALL2DD` | `fmin(x, y)` |
| `double(double,int)` | `CCALL2DI` | `ldexp(x, e)` |
| `double(int,double)` | `CCALL2ID` | `int_double_sum(a, b)` |
| `float(float,int)` | `CCALL2FI` | `scale_fi(x, n)` |
| `float(float,float)` | `CCALL2FF` | `hypotf(x, y)`, `hypotf(3, 4)` |
| `float(int,float)` | `CCALL2IF` | `int_float_scale(n, x)` |
| `double(float,double)` | `CCALL2FD` | `float_double_scale(a, b)` |
| `double(double,float)` | `CCALL2DF` | `double_float_scale(a, b)` |
| `double(double,double,double)` | `CCALL3DD` | `fma(x, y, z)` |
| `double(double,double,int)` | `CCALL3DDI` | `ddi_scale(x, y, n)` |
| `double(double,int,double)` | `CCALL3DID` | `did_scale(x, n, y)` |
| `double(int,double,double)` | `CCALL3IDD` | `idd_scale(n, x, y)` |

Recorded arguments come from `MOVE`, `LOADK`/`LOADF`, supported float
arithmetic, and direct cdata reads (`CGETF`/`CPGETF`/float field reads).
Runtime guards check function identity and argument tags. Callback cdata is
always rejected.

Known J4 boundaries:

- `float(float)` accepts MOVE/LOADF/arithmetic and direct cdata-array
  reads (`sqrtf(arr[i])`).
- `B == 0` multret calls, varargs, aggregate arguments/returns, and general
  `ffi.new` calls remain interpreter-side.
- A C function loaded via `GETUPVAL` traces only through the guarded
  `ULOAD` closure-identity path.
- Struct/pointer cdata fields trace for 32-bit int and double reads;
  64-bit reads stay interpreter-side except for the fused in-place forms
  below.

### Fused int64 array operations

J4 recognises the canonical in-place shape `a[k] = a[k] <op> const` (plus
`a[k] = b[k]`, `a[k] = <unary> a[k]` and `a[k] = <Lua integer>`) and runs
it as one allocation-free helper call per iteration:

| Source shape | IR op | Semantics |
| --- | --- | --- |
| `a[k] = a[k] + n`, `- n` | `CADDI64` | two's-complement wrap |
| `a[k] = a[k] * n` | `CMULI64` | two's-complement wrap |
| `a[k] = a[k] // n` | `CDIVI64` / `CUDIVI64` | truncates toward zero; unsigned for `uint64_t` |
| `a[k] = a[k] % n` | `CMODI64` / `CUMODI64` | truncates toward zero; unsigned for `uint64_t` |
| `a[k] = a[k] & n` (also OR/XOR) | `CBANDI64`, `CBORI64`, `CBXORI64` | 64-bit bitwise |
| `a[k] = a[k] << n`, `>> n` | `CSHLI64`, `CSHRI64` | logical shift, count masked to six bits |
| `a[k] = -a[k]`, `~a[k]` | `CNEGI64`, `CBNOTI64` | wrap-defined negation / bitwise not |
| `a[k] = b[k]` | `CCPYI64` | raw 8-byte copy |
| `a[k] = <Lua integer>` | `CSETI64` | integer conversion |

Constants are kept as full 64-bit values.  Signed division and modulo wrap
`INT64_MIN / -1` to `INT64_MIN` and return `0` for `INT64_MIN % -1`, as the
interpreter does, rather than invoking C undefined behaviour.  The shape
must be adjacent in the bytecode and use the same array object; anything
else (a different destination, an intervening instruction, a metamethod, or
a dynamic operand) falls back to the interpreter at the original PC.

### Cdata fields and 64-bit reads

`long`/`int64_t` array reads yield **cdata int64 values**, not Lua integers,
so a loop such as `x = x + s.lp[i]` accumulates cdata.  J4 does not model
general cdata arithmetic values: only the fused in-place array forms above
are compiled, and a loop that materialises cdata in a register stays
interpreter-side.  Forcing `TAG_USERDATA` onto struct/pointer cdata makes
the recorder accept the trace and then treat the cdata payload as an
integer, which is a miscompile.  Struct/pointer cdata may trace when every
field read is a 32-bit integer or double (`int *`, `int`/`double` struct
fields).  Reads that would produce cdata int64 (`long`, `int64_t`,
pointer-sized integers) are rejected in both the integer and float
analyzers and stay interpreter-side until general cdata arithmetic is
modelled.
