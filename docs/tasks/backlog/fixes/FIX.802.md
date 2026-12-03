---
id: "FIX.802"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "release-build"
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

Updated: 2026-12-02 CET
Commit: none
Implemented: nothing
Validation: none
Next action: build twice from one commit and list which files differ, then find each one's source of change
Blockers / unverified: none
