---
id: "FIX.1135"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "FIX.1487, 1135, 1136: capture smoke, release export"
stage: "handed-over"
branch: "fix/1135-1136-export-1223"
worktree: "trusting-kalam-d3638b"
assignment: {"session": "3d54c1ec-5f31-4473-9c35-af5d5eddfd7d", "name": "FIX.1487, 1135, 1136: capture smoke, release export", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "trusting-kalam-d3638b", "branch": "fix/1135-1136-export-1223", "started": "2026-12-23T16:23:19Z"}
implementers: ["3d54c1ec-5f31-4473-9c35-af5d5eddfd7d", "FIX.1486 and FIX.1487 capture refusals", "FIX.1487, 1135, 1136: capture smoke, release export"]
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "c009606e6024", "verdict": "land", "check": ["test_export_filters.py"], "source": "<storage>/topics/stabilize-1223/1135-1136-review.md", "topic": {}, "recorded_by": "3d54c1ec-5f31-4473-9c35-af5d5eddfd7d"}
---

# FIX.1135 — Release export packs native/*.key stamps (Linux release preset does not exclude native/)
## Goal and scope

The v0.2.2 export (tools/release/build.sh, preset "Linux release") packed the untracked `native/bin/*.so.key` stamps a worktree's setup leaves, and Godot failed parsing them ("Error parsing key '-15616'"). Only the web preset excludes `native/*`; the desktop presets' exclude filters do not.

Fact and owner: release export (tools/release/build.sh, export_presets.cfg); owner the release role.

## Acceptance

- No release preset packs a file under `native/` that the game does not load (the stamps at least); the GDExtension libraries still ship as before.
- A build from a worktree with the stamps present exports cleanly.

## Validation

tools/release/build.sh in a worktree after tools/worktree_setup.sh, with the stamps present; tests/test_export_presets* if one exists, else a check that the release presets exclude them.

Named checks: tests/test_export_filters.py asserts that no release preset packs a file under native/ that the game does not load, the .so.key stamps included.

## Decisions and evidence

2026-12-14 v0.2.2 build attempt 1 (storage/releases/v0.2.2.export.failed1.log). Workaround used: the stamps moved out of the build worktree before the build.

## Handoff / resume

Updated: 2026-12-14 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: fix as above
Blockers / unverified: none

## Note 2026-12-23

Cause: the stamps end in .key, a crypto key to Godot, so all_resources packs them. All game presets now leave out native/bin/*; libraries ship through the .gdextension. Shown on a small made-up project, not on a full release: at the next build check that each platform's libraries are there.

## Independent review 2026-12-23 · c009606e6024 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: c009606e6024
- verdict: land
- check: test_export_filters.py
- source: <storage>/topics/stabilize-1223/1135-1136-review.md
- recorded_by: 3d54c1ec-5f31-4473-9c35-af5d5eddfd7d
