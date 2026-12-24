---
id: "FIX.955"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
stage: "handed-over"
branch: "fix/955-quake-dot-1224@4f36bd78f4bbc7719b463c64889939563970968b"
worktree: "mume3d-bf-955"
stage_note: "Gate PASSED on the tip (gate-955-c.log), fx_player, material_library, shader_warmup and warm_kinds smokes passed; reviewed LAND on the tip. handover_check refuses only for the old Godot import on arch. No bake."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-955", "branch": "fix/955-quake-dot-1224@4f36bd78f4bbc7719b463c64889939563970968b", "started": "2026-12-24T18:09:20Z"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet worker of the Bugfixing session", "worker FIX.955"]
review: {"reviewer": "fresh reviewer FIX.955", "day": "2026-12-24", "sha": "52b034715f87", "verdict": "land", "check": ["fx_player_smoke"], "source": "storage/topics/bugfixing-1223/review-955.md, third look, judged 4f36bd78f4; since then only the merge of main, one conflict (both sides kept), read by the Bugfixing session", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
---

# FIX.955 — A stray dark dot in the earthquake wave
## Goal and scope

A small dark dot shows inside the earthquake's ground wave in the FEAT.521 pictures. Find where it comes from (a
particle, a decal centre or the wave's shader at its origin) and remove its cause.

Fact and owner: fx.event_look (FxPlayer / FxShow earthquake look)

## Acceptance

- The earthquake wave draws no dark dot on Forward+, Mobile and Compatibility.

## Validation

Close picture of the wave on each renderer (fx_capture.gd); quick_gate.

Named checks: a new test: fx_earthquake_wave_smoke.gd (to be written by the fix: the earthquake wave draws no dark dot on Forward+, Mobile and Compatibility).

## Decisions and evidence

Seen in FEAT.521's pictures (<storage>/fx521/pictures), 2026-12-05.

## Re-check 2026-12-17 (old bugs batch 22)

Checked against origin/main c2edf61d5d. `_quake` in the fx_show tool has not changed since 822d24a993, and FEAT.521's pictures are gone from storage, so nothing in code or data shows whether the dot is still drawn. Its likely sources, from the code: the dark grit particles of the quake (GRIT), the caster figure, or the smoke's mix-blended material. Picture that would prove it: fx_capture shots earthquake-wave and earthquake-late, on Forward+, Mobile and Compatibility. If the dot shows, hide each of the three in turn.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: nothing yet
Validation: none
Next action: reproduce in fx_capture and find the dot's source
Blockers / unverified: none

## Capture

Room: unknown, ask the ticket's owner (the earthquake wave is seen in a close picture from fx_capture.gd).
Next action: fx_capture earthquake-wave and earthquake-late on the three renderers; if the dot shows, hide grit, caster and smoke in turn
Blockers / unverified: needs pictures; nothing in code proves it either way

## Audit 2026-12-20

Returned from `needs-verification` to `open`: nothing implemented yet; earthquake dot needs reproduction in `fx_capture`.

## Independent review 2026-12-24 · 77d14b7ab5c3 · fresh reviewer FIX.955

- reviewer: fresh reviewer FIX.955
- day: 2026-12-24
- sha: 77d14b7ab5c3
- verdict: land
- check: fx_player_smoke
- source: storage/topics/bugfixing-1223/review-955.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 4f36bd78f4bb · fresh reviewer FIX.955

- reviewer: fresh reviewer FIX.955
- day: 2026-12-24
- sha: 4f36bd78f4bb
- verdict: land
- check: fx_player_smoke
- source: storage/topics/bugfixing-1223/review-955.md, third look
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 52b034715f87 · fresh reviewer FIX.955

- reviewer: fresh reviewer FIX.955
- day: 2026-12-24
- sha: 52b034715f87
- verdict: land
- check: fx_player_smoke
- source: storage/topics/bugfixing-1223/review-955.md, third look, judged 4f36bd78f4; since then only the merge of main, one conflict (both sides kept), read by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
