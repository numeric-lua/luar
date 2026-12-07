# Release process

This page is the normative checklist for cutting a Luar release.  It records
the sequence used for 0.242.0, including the parts that no test exercises
(version pins, CI paths, tarball contents).

## Versioning

- Luar uses `0.MINOR.PATCH` for the runtime and its extension API.  The
  Lua language surface follows upstream Lua; Luar is 5.5-only.
- The SONAME/SOVERSION stays `0` (`libluar.so.0`).  A release changes only
  the real file name (`libluar.so.0.242.0`) and the macOS
  `current_version`, not the `.0` names.
- Tags are annotated, named `vX.Y.Z`, with the message `Luar X.Y.Z`.
- `main` may carry commits after the last tag.  `CHANGELOG.md` starts a new
  `## Unreleased` section for them; release entries are thematic blocks
  (`FFI`, `JIT`, `Tooling`, `Tests`), not one bullet per field case.
- Historical release notes (`doc/release-notes-X.Y.Z.md`) and CHANGELOG
  sections are immutable after the tag.

## Checklist

### 1. Freeze the tree

- Every intended change is committed; `git status --porcelain` is empty.
- The surface being released is green (see step 5).  Do not mix a release
  commit with feature work.

### 2. Bump the version

Change all current-version sites, then prove none remain outside history:

```sh
grep -rln '0\.OLD\.0' --exclude-dir=.git --exclude-dir=tests/tmp .
```

Then run the mechanical consistency check (it skips the dirty-tree test
while the bump is being prepared):

```sh
make release-check RELEASE_CHECK_ARGS=--allow-dirty
```

Expected sites (0.242.0 example): `Makefile`, `src/Makefile`,
`src/luar_version.h` (minor and string), `README.md` (banner, status,
soname examples, CLI output, changelog link), `doc/architecture.md`,
`doc/jit-design.md`, `doc/performance.md` (current snapshot reference),
`etc/luar.pc`, `man/luar.1` (date and version), `.github/workflows/ci.yml`
(Linux install, pkg-config and macOS dylib pins), `tests/smoke.lua`,
`tests/compat/extensions.lua`, `tests/embed/embed.c`, `tests/shared.sh`,
and the `tests/compat/milestone_*.lua` version pins (the milestone smoke
tests track the current release).
Leave `CHANGELOG.md` history and `doc/release-notes-*` untouched.

### 3. Refresh the upstream baseline

`src/Makefile` is a tracked upstream file, so bumping `VERSION?=` changes
its baseline hash:

```sh
tools/upstream-check.sh            # must show only the reviewed change
tools/upstream-check.sh --update
git diff tools/upstream-baseline.txt   # one hash row, no collateral drift
tools/upstream-check.sh            # OK
```

Never hand-edit the baseline.

### 4. Changelog and release notes

- Move `## Unreleased` to `## [X.Y.Z] — YYYY-MM-DD` with thematic blocks.
- Add `doc/release-notes-X.Y.Z.md`: title, intro, `## Highlights`,
  `## Verification`, `## Known limitations`.  State only commands that
  actually ran and their results; link the gate report/performance page
  for numbers rather than freezing host-specific figures.
- Link the new notes from the README documentation list.

### 5. Verification matrix

Run from a normal (non-sanitizer) build, in this order:

```sh
make clean
make test                                  # 233 core files, diff 5/5
make WITH_FFI=1 test                       # 233 core + 311 FFI
make JIT=0 test                            # 233 core, no JIT tier
make WITH_FFI=1 test-fuzz                  # 5000 deterministic cdef cases
make WITH_FFI=1 shared test-shared         # SONAME, exports, C ABI, pkg-config
tests/upstream/run.sh --jobs 4             # official suite 31/31 + canonical
make WITH_FFI=1 test-asan                  # clean ASan/UBSan + suites + fuzz
make clean                                 # ASan objects are not normal objects
make WITH_FFI=1 build                      # restore the normal FFI build
tools/upstream-check.sh
```

Notes:

- Always pass `WITH_FFI=1` to `test-shared`; a bare `make test-shared`
  reconfigures the tree to `WITH_FFI=0` through `config-check`.
- `tests/asan.sh` leaves a sanitizer build; `make clean` is mandatory
  before normal timings.
- `tests/upstream/run.sh` preserves the current `src/.ffi`/`src/.jit`
  stamps (override with `WITH_FFI=`/`WITH_JIT=`).

### 6. Benchmark gate

On a normal FFI build with stock Lua 5.5.1 and LuaJIT available:

```sh
make bench-gate
```

It must print `gate: PASS (14 checked)` and write
`tests/tmp/bench-gate.md`.  A missing benchmark or a limit failure blocks
the release.  Limits live in `bench/bench.lua`; tightening one is a
deliberate decision documented in `doc/performance.md`.  Do not commit
generated benchmark output.

The J4 call families are gated separately:

```sh
make j4-gate
```

It must print `j4-gate: PASS` (currently 11 families).  This catches an
inliner silently falling back even when the whole-program gate has enough
headroom to hide it.

### 7. Commit, tag, tarball

```sh
git add -A
git commit -m 'release: Luar X.Y.Z'
make release-check                  # clean tree, version sites, notes, baseline
make test-dist                    # archives HEAD, extracts, builds, checks -v
sha256sum luar-X.Y.Z.tar.gz
git tag -a vX.Y.Z -m "Luar X.Y.Z"
```

`make dist`/`test-dist` require a clean tree and archive only committed
files.  Run `test-dist` **after** the release commit, never before.
Attach the tarball and its SHA-256 to the GitHub release.

### 8. Publish and verify

```sh
git push origin main
git push origin vX.Y.Z
# The Release workflow owns the GitHub release: wait for it to succeed.
gh run list --event push --limit 5
gh run watch <release-run-id> --exit-status
gh release upload vX.Y.Z luar-X.Y.Z.tar.gz --clobber
gh release view vX.Y.Z --json tagName,assets,url
```

Do **not** run `gh release create` for a tagged release.  The shared
workflow creates the GitHub release from the `CHANGELOG.md` section (or
generated notes), and it deliberately fails if a release already exists;
creating one manually first makes the workflow red even though the tag and
the tarball are fine.  The workflow does not attach the custom tarball, so
upload it after the workflow succeeds.  Confirm the remote tag points at
the release commit and the asset digest matches `sha256sum`.

If a tag was published with a bad release/test pin, do not rewrite the tag:
ship the next patch release (for example 0.302.0 -> 0.302.1) and leave the
old release in place for history.

## Changelog section ownership

The Release workflow reads the `## [VERSION]` section from `CHANGELOG.md`
to build the GitHub release body.  If that section is missing or not at the
top of the file, the workflow silently falls back to generated notes.  A
release therefore requires:

- `CHANGELOG.md` starts with the `# Changelog` header;
- the **first** `## [` section is exactly the version being tagged;
- exactly one section exists for that version.

`tools/release-check.sh` enforces these three conditions before a tag is
created.  Do not rely on a later section or on a previous release's text.

## Gotchas

- `make distclean` deletes the tarball; do not run it after `make dist`.
- A dirty **or untracked** file makes `make dist` fail.  The release notes
  and every version site must be in the release commit.
- The baseline is coupled to `src/Makefile`; any further edit there
  invalidates it and CI fails until `--update` is committed.
- The macOS CI job is `continue-on-error`, so wrong dylib pins are
  invisible to the Linux gate; check the three macOS paths by hand.
- `man/`, README, architecture and CI pins are not exercised by
  `make test`; only `tests/shared.sh` cross-checks `luar.pc` against the
  header.
- Old `src/libluar.so.X.Y.Z` files are ignored by git and are not removed
  by `make clean` (which removes the current version); delete them when
  preparing a clean artifact directory.
- After the release, start a fresh `## Unreleased` section for `main`;
  never rewrite a tagged release note.
