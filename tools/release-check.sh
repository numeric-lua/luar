#!/usr/bin/env bash
# tools/release-check.sh -- verify the version sites before tagging a release.
#
# Usage: tools/release-check.sh [--allow-dirty] [--expect-tag]
#
# --allow-dirty  skip the clean-worktree check (useful while preparing the
#                release commit)
# --expect-tag   also require the annotated tag vX.Y.Z to exist
#
# The check is intentionally textual: the version pins live in Makefiles,
# docs, CI, tests and packaging metadata, and no runtime test reads all of
# them.  Keep this file in sync with doc/release-process.md.
set -euo pipefail

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd -- "$ROOT"

ALLOW_DIRTY=0
EXPECT_TAG=0
for arg in "$@"; do
  case "$arg" in
    --allow-dirty) ALLOW_DIRTY=1 ;;
    --expect-tag) EXPECT_TAG=1 ;;
    -h|--help)
      sed -n '2,12p' "$0"
      exit 0
      ;;
    *) echo "release-check: unknown argument: $arg" >&2; exit 2 ;;
  esac
done

failures=0
checked=0
fail () { printf 'FAIL %s\n' "$*" >&2; failures=$((failures + 1)); }

check_file () {
  local file=$1
  [ -f "$file" ] || { fail "missing file $file"; return; }
}

# Fixed-string presence check.
check () {
  local file=$1 pattern=$2 what=$3
  checked=$((checked + 1))
  check_file "$file"
  if ! grep -Fq -- "$pattern" "$file"; then
    fail "$file: missing $what (looked for: $pattern)"
  fi
}

check_regex () {
  local file=$1 pattern=$2 what=$3
  checked=$((checked + 1))
  check_file "$file"
  if ! grep -Eq -- "$pattern" "$file"; then
    fail "$file: missing $what (pattern: $pattern)"
  fi
}

VERSION=$(sed -n \
  's/^#define[[:space:]]*LUAR_VERSION[[:space:]]*"\([^"]*\)".*/\1/p' \
  src/luar_version.h | head -n 1)
[ -n "$VERSION" ] || { echo "release-check: cannot read LUAR_VERSION" >&2; exit 2; }
MAJOR=${VERSION%%.*}
REST=${VERSION#*.}
MINOR=${REST%%.*}
PATCH=${REST#*.}

echo "release-check: version $VERSION"

check_regex src/luar_version.h \
  "^#define[[:space:]]+LUAR_VERSION_MAJOR[[:space:]]+$MAJOR$" "major macro"
check_regex src/luar_version.h \
  "^#define[[:space:]]+LUAR_VERSION_MINOR[[:space:]]+$MINOR$" "minor macro"
check_regex src/luar_version.h \
  "^#define[[:space:]]+LUAR_VERSION_PATCH[[:space:]]+$PATCH$" "patch macro"

check Makefile "VERSION= $VERSION" "VERSION"
check src/Makefile "VERSION?= $VERSION" "VERSION fallback"
check etc/luar.pc "Version: $VERSION" "pkg-config version"
check man/luar.1 "Luar $VERSION" "man page version"

check README.md "Luar $VERSION (Lua 5.5.1)" "banner"
check README.md "## Status ($VERSION)" "status heading"
check doc/architecture.md "Status: $VERSION" "architecture status"
check doc/jit-design.md "Implementation status ($VERSION)" "JIT status heading"

check tests/smoke.lua "luar.version == \"$VERSION\"" "smoke version"
check tests/compat/extensions.lua "H.eq(luar.version, \"$VERSION\")" \
  "compat luar.version"
check tests/compat/extensions.lua "\"Luar $VERSION\"" "compat jit.version"
IFS=. read -r VMAJOR VMINOR VPATCH <<EOF
$VERSION
EOF
VNUM=$((10#$VMAJOR * 10000 + 10#$VMINOR * 100 + 10#$VPATCH))
for f in tests/compat/milestone_*.lua; do
  check "$f" "luar.version, \"$VERSION\"" "milestone version pin"
  check "$f" "luar.version_num, $VNUM" "milestone version_num pin"
  if grep -q 'jit.version' "$f" 2>/dev/null; then
    check "$f" "jit.version, \"Luar $VERSION\"" "milestone jit.version pin"
  fi
done
check tests/embed/embed.c "luar_version(), \"$VERSION\"" "embed luar_version"
check tests/embed/embed.c "lua_tostring(L, -1), \"$VERSION\"" "embed luar.version"
check tests/shared.sh "\"Luar $VERSION (Lua 5.5.1)\"" "shared banner"
check tests/shared.sh "\"$VERSION|Lua 5.5.1|42\"" "shared version output"

check .github/workflows/ci.yml "libluar.so.$VERSION" "CI Linux soname"
check .github/workflows/ci.yml "libluar.$VERSION.dylib" "CI macOS dylib"
check .github/workflows/ci.yml "Luar $VERSION" "CI banner"
check .github/workflows/ci.yml "= \"$VERSION\"" "CI pkg-config version"

NOTE_VERSION=$VERSION
if [ "$PATCH" = 0 ]; then
  NOTE_VERSION="$MAJOR.$MINOR"
fi
check_file "doc/release-notes-$NOTE_VERSION.md"

# The Release workflow reads the changelog section for the tag; a missing or
# misplaced section silently falls back to generated notes.  Pin the header
# and require this version to be the first changelog section.
checked=$((checked + 1))
if [ ! -f CHANGELOG.md ] ||    [ "$(sed -n '1p' CHANGELOG.md)" != "# Changelog" ]; then
  fail "CHANGELOG.md is missing its '# Changelog' header"
fi
checked=$((checked + 1))
first_section=$(grep -m1 '^## \[' CHANGELOG.md || true)
case "$first_section" in
  "## [$VERSION]"*) ;;
  *) fail "CHANGELOG.md first section is '$first_section', expected '## [$VERSION]' (top of file)" ;;
esac
checked=$((checked + 1))
section_count=$(grep -Fc "## [$VERSION]" CHANGELOG.md || true)
[ "$section_count" = 1 ] || \
  fail "CHANGELOG.md has $section_count sections for $VERSION (expected 1)"

if [ -x src/luar ]; then
  checked=$((checked + 1))
  if ! ./src/luar -v 2>&1 | grep -Fq "Luar $VERSION"; then
    fail "src/luar -v does not report $VERSION (rebuild?)"
  fi
else
  echo "release-check: note: src/luar not built; skipping binary check" >&2
fi

if [ "$ALLOW_DIRTY" = 0 ]; then
  checked=$((checked + 1))
  if [ -n "$(git status --porcelain)" ]; then
    fail "working tree is dirty (commit or use --allow-dirty)"
  fi
fi

if [ "$EXPECT_TAG" = 1 ]; then
  checked=$((checked + 1))
  if ! git rev-parse -q --verify "refs/tags/v$VERSION" >/dev/null; then
    fail "tag v$VERSION does not exist"
  fi
fi

# The upstream baseline is coupled to src/Makefile; this is the same check
# the CI gate runs, kept here so a release cannot forget it.
checked=$((checked + 1))
if ! tools/upstream-check.sh >/dev/null 2>&1; then
  fail "tools/upstream-check.sh failed"
fi

if [ "$failures" -ne 0 ]; then
  echo "release-check: FAILED ($failures of $checked checks)" >&2
  exit 1
fi
echo "release-check: OK ($checked checks)"
