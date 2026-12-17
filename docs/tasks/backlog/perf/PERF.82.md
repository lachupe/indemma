---
id: "PERF.82"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.82 — A landing imports only when something to import changed; a text-only landing waits for no Godot slot
## Goal and scope

Found by the coordinator on 2026-12-09 with eight text-only landings queued: every landing, a text-only one too, runs
`tools/sync_checkout.sh`'s Godot import under `tools/godot_slot.sh --exclusive`, so each waited eight minutes and more
behind other sessions' gates for an import that had nothing to import. And `tools/land.sh` without `--gate` or
`--no-tests` reran the whole fast tier, 474 tests, for one branch.

Wanted: a landing decides from the files it brings whether anything needs an import (scripts, scenes, assets, the
project file) and takes no slot when nothing does; a text-only landing (ADR 0057) touches no Godot at all; the default
mode of land.sh runs the tests its branch's files choose, as the quick gate does, not the whole tier.

Owned paths: `tools/land.sh`, `tools/sync_checkout.sh`, `tools/land_package.sh` (landing tools: lands alone, between
packages). Belongs with PERF.80 (a resume re-runs only what its fix touched) and may be its first slice; the user's
rule for both, 2026-12-09: "Every step is SINGLE, every step is RESUMABLE" / "This is a MUST".

Fact and owner: none new.

## Acceptance

- A landing whose files need no import takes no Godot slot and says so in its log.
- A text-only landing finishes without waiting for any slot, however long the slot queue is.
- land.sh's default mode runs the tests chosen from the branch's files; the whole tier runs only when asked.
- A landing that does bring a script, a scene or an asset imports as today.

## Validation

The landing tools' Python and shell tests; a text-only and a script-changing landing on a scratch branch, timed beside
a held slot.

## Decisions and evidence

- The coordinator's measurement, 2026-12-09: eight text landings, each 8+ minutes behind gates; the fast tier's 474
  tests run for one branch.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: see Goal and scope
Blockers / unverified: no landing-tool change while packages run (the coordinator, 2026-12-09)

2026-12-17 audit: still open; tools/sync_checkout.sh imports only when the diff holds an asset or class change ("import not needed" otherwise) and land.sh picks tests by changed files (tools/pick_tests.py), but the timed text-only landing beside a held slot was not checked here and no PERF.82 commit exists.
