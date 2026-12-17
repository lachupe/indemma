---
id: "FIX.802"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/repro-builds-802"
---

# FIX.802 — Release builds are not reproducible: rebuilt DLLs and unchanged packs (murals, emaceart) change bytes, so every update re-downloads them
## Goal and scope

Found in FIX.760 (2026-12-02, the Release build session): two Windows builds of the same tree but for a launcher
string and one code line (tools/release/build.sh, B with --previous=A) gave new bytes for files nobody changed:
band_body.dll, gag_index.dll and mumecore_godot.dll (native.sh rebuilt them: PE timestamps or paths in the binary),
packs/murals.pck and packs/emaceart.pck (same size, other bytes: the export's order or a stamp). So the packer gives
them a new version and every update re-downloads them (139 MB here; up to whole packs). ADR 0193's "one base plus one
delta" assumes unchanged files keep their bytes.

The Coordinator, 2026-12-02: P1 for the release ("every update re-downloading unchanged packs is a release blocker");
goal: the release (goals.md has no release row yet; filed under goal 3 by the Coordinator).

Fact and owner: "a release file's bytes": tools/release/build.sh (export) and native.sh (libraries); the packer's
version rule (tools/release/packer.py) stays.

## Acceptance

- Two builds of one commit give byte-identical files for every pack and library (a check in build.sh or a test that
  builds twice small).
- An update built after a one-line code change fetches only the code pack (and the launcher when it changed).

## Validation

Build twice from one commit and compare sums; the FIX.760 A/B pair as the first case (<storage>/tmp/win760).

## Decisions and evidence

- Ideas to check: native.sh with SOURCE_DATE_EPOCH, `-Wl,--no-insert-timestamp` (MinGW) and -ffile-prefix-map; the
  export's pack order and any time stamp in .pck headers or imported resources; the packer could compare a pack's
  content sums rather than its bytes (it has `content` per pack) if the export cannot be made stable.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: branch fix/repro-builds-802
Implemented: causes found per file kind (evidence: <storage>/fix802/NOTES.md). DLLs: MinGW ld and strip write the
build time into the COFF header (+ checksum, export directory): native.sh links with --no-insert-timestamp, runs with
SOURCE_DATE_EPOCH=0 and refuses a DLL whose stamp is not 0; two Windows builds are now byte-identical (the Linux .so
already were). Packs: two exports from one import cache are byte-identical; a reimport changes every imported model
scene (.scn) only in Godot's random PackedScene node_ids, so packer.py's content sum zeroes them (canonical) and, with
--previous, a pack (or the launcher) of unchanged content ships the previous build's file. Check:
tools/release/same_build.py A B (two builds of one commit, names every differing entry and file in a pack); tests
test_release_packer (canonical, kept bytes) and test_release_same_build.
Validation: native.sh twice per platform (identical after the fix); --export-pack twice (identical); murals/emaceart
reimported, exported again and packed against the first: both kept version and bytes.
Slice 1 (2026-12-04, Fable's review LAND AFTER CHANGES: the code is sound; the ticket's own check is not run yet, so
this lands as a slice without a Fixes trailer): the parts above, plus a test for a scene of whole blocks (an empty last
block) and the manual's line on write_pck's layout. The one-time version bump covers every pack holding a compressed
.scn/.res, not only the model packs. Later, optional: a facts.json row for pack identity (owner packer.py, drawn_check
tests/test_release_packer.py).
Next action: run tools/release/same_build.py A B on the next release build pair (build.sh twice, both platforms, with
signing, compress and merge; the second with --previous= the first).
Blockers / unverified: a full build.sh twice (both platforms, signing, compress) not run; the first build after this
lands sees every pack's content sum change once (the definition changed), so packs get new versions one time.

### Slice 2 (2026-12-05, evidence from the v0.0.1 builds; the ticket's own check still owed)

- Two exports from one import cache (Linux --export-release, Windows --export-pack, same commit): every non-engine pack
  came out with the same content; packer kept the Linux bytes for code and murals ("same content as the previous
  build, its bytes kept") and the rest were byte-identical, so merge.py accepted them (0.0.1-test.1 and v0.0.1).
- Not run yet: build.sh twice for one platform at one commit and tools/release/same_build.py A B (the Linux A2 build
  was stopped for a package and then gave way to the public release). Next action unchanged.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 582fabb150 and 42d374c250 landed; v0.0.1 slice 2 evidence; build-twice check still owed
