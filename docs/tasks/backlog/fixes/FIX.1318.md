---
id: "FIX.1318"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "native_bands_smoke: every ruin_wall body alike between GDScript and native; meshy_looks_smoke: a quarry keeps its wagon"}
topic_plan: "self"
fast_check: "native_bands_smoke"
deep_check: "meshy_looks_smoke"
landed: "5bde9c8cd1da 2026-12-21"
implementers: ["159b905a-063f-431f-a5ec-0fb8f01f11b7", "Models generator procedural model replacement"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["native_bands_smoke", "meshy_looks_smoke"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "5bde9c8cd1da 2026-12-21", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1318 — FEAT.682 follow-up: the native ruin band mirrors the new ruin wall models, and stone blocks and rubble keep their companion pieces
## Goal and scope

Request: the coordinator, 2026-12-20 21:07, on the package win1300-1220 with FEAT.682: "extra fast suite native_bands_smoke
differs in all six ruin_wall bodies (GDScript new models vs native). Main 0e24cf25e8 passes. meshy_looks_smoke also expects
old quarry wagon. Track separately". FEAT.682 is the user's "Replace all following" of 2026-12-19.

Outcome: two defects of FEAT.682 removed at their source.
1. The ruin_wall band has two writers, SideKindBands.ruin() (GDScript) and ruin() in native/band_body/src/body.cpp (the C++
   band body, fast rooms). FEAT.682 changed only the GDScript one (the desolation ruin wall models, run and breach, with
   fallen masonry, in place of one plinth stone stretched into blocks); the native one still drew the plinth. The native
   ruin() is ported to the same models, the same random draws in the same order (arguments drawn into locals first).
2. FEAT.682's kit assign replaced the whole piece list of stone_blocks and rubble, dropping their companions: the hand's
   wagon of stones (2026-10-16), the arcane block piles, the rustic stone heaps and the boulder. They are back beside the
   new first piece; the catalogue no longer assigns those two kinds (a reinstall would drop them again).

Depends on: FEAT.682.
Constraints: ADR 0212 (one owner per fact; a mirror changes with its twin); hand choices are never dropped silently.

## Acceptance

- native_bands_smoke: every ruin_wall body alike between GDScript and native.
- meshy_looks_smoke: a quarry's blocks have the wagon of stones.

## Validation

native_bands_smoke, meshy_looks_smoke, props_smoke on the test machine; the landing gate.

## Decisions and evidence

- 2026-12-20: found by the coordinator's package suite (message c4916e075b95).

## Handoff / resume

Updated: 2026-12-20 (CET)
Commit: branch fix/ruin-band-native-1220 (worktree mume3d-ruinnative-1220)
Implemented: port and restore, not yet tested.
Validation: pending.
Next action: build native, run the three smokes on the test machine.
Blockers / unverified: none

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: native_bands_smoke, meshy_looks_smoke
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
