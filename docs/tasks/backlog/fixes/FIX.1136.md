---
id: "FIX.1136"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "FIX.1487, 1135, 1136: capture smoke, release export"
stage: "handed-over"
branch: "fix/1135-1136-export-1223"
worktree: "trusting-kalam-d3638b"
assignment: {"session": "3d54c1ec-5f31-4473-9c35-af5d5eddfd7d", "name": "FIX.1487, 1135, 1136: capture smoke, release export", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "trusting-kalam-d3638b", "branch": "fix/1135-1136-export-1223", "started": "2026-12-23T16:24:00Z"}
implementers: ["3d54c1ec-5f31-4473-9c35-af5d5eddfd7d", "FIX.1486 and FIX.1487 capture refusals", "FIX.1487, 1135, 1136: capture smoke, release export"]
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "c009606e6024", "verdict": "land", "check": ["test_release_step_arguments.py"], "source": "<storage>/topics/stabilize-1223/1135-1136-review.md", "topic": {}, "recorded_by": "3d54c1ec-5f31-4473-9c35-af5d5eddfd7d"}
---

# FIX.1136 — build.sh export: xvfb-run -a fails on a stale display lock (exit 1, clean log)
## Goal and scope

tools/release/build.sh runs the export under `xvfb-run -a`. `-a` picks the first display without a X display lock file (`.X<n>-lock` in the system temp folder); a stale lock (dead pid) on :99 made it pick :100, where an orphaned lockless Xvfb from 2026-12-03 still listened. The new Xvfb died at once ("server already running"), Godot ran without it and exited 0 (godot-slots runs.log code=0), and xvfb-run's cleanup `kill` of the dead server failed under `set -e`, exit 1: "build.sh: the export failed" with a clean export.log.

Fact and owner: release export (tools/release/build.sh, export_presets.cfg); owner the release role.

## Acceptance

- The export's display does not depend on xvfb-run's lock-only probe: a display that cannot start is reported as such, never as an export failure; a clean export with exit 0 from Godot is not a failure.
- The same applies to every other tool that runs `xvfb-run -a` (grep the tree).

## Validation

Reproduce: a stale lock file for display 99 and a server on :100 without a lock; build.sh's export must start or say the display failed.

Named checks: tests/test_release_step_arguments.py asserts that the export's display does not depend on xvfb-run's lock-only probe, and a display that cannot start is reported as such.

## Decisions and evidence

2026-12-14 v0.2.2 attempts 2-3 (storage/releases/v0.2.2.build.failed3.log, v0.2.2.export.failed3.log). Workaround: the stale :99 lock removed. The orphaned Xvfb :100 (pid 1329959) is still running; nobody claimed it.

## Handoff / resume

Updated: 2026-12-14 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: fix as above
Blockers / unverified: none

## Note 2026-12-23

Cause: xvfb-run -a looks at lock files only. tools/xvfb.sh skips any display with a lock, socket or kernel listener, answers with the command's own exit code, and exits 69 when no display starts. Reproduced on arch (old rc 1, new ok).

## Independent review 2026-12-23 · c009606e6024 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: c009606e6024
- verdict: land
- check: test_release_step_arguments.py
- source: <storage>/topics/stabilize-1223/1135-1136-review.md
- recorded_by: 3d54c1ec-5f31-4473-9c35-af5d5eddfd7d
