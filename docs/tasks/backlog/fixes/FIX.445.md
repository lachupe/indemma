---
id: "FIX.445"
kind: "fix"
status: "superseded"
priority: "P2"
area: "bake/process"
renamed_from: []
owner: "unassigned"
superseded_by: "ADR 0273"
closed: "2026-12-12"
---

# FIX.445 — Bake process: data files the Godot steps read are not stale inputs, and baked portal fields are dropped
## Goal and scope

Three process faults from the bake review. (1) land.sh decides bake or no bake from stale.py, which does not see data files the edge and settle steps read (data/vocab/room_words.json, data/door_models.json, data/props/ways.json, rules.json, overlay words and found spaces' kind/icon): a branch that edits them lands "fresh" with yesterday's door looks, FIX.428's class on the data side. land.sh also passes no `map=`, so an MMapper map change never asks for a bake. (2) `EdgeWays._carry_looks()` keeps only front, leaf and ramp: after any stamp change a natural cave mouth becomes a built one and a stone slab a plain door; the fix names the portal keys once (`DoorLook.PORTAL_KEYS`) with a test. (3) The Tharbad-class ratchets rise with every squeeze batch: record in FEAT.223 that the one-room fast path covers height edits only (layout edits bake about 20 minutes).
Fix: `gd_files()` also collects `res://data/` literals of the Godot reach as inputs tagged `godot`, with a test that every such literal is an input or an explicit NOT_READ; `map=` passed in land.sh; portal keys carried whole. (The `release.sh --probe` crash, review finding 1, has landed as 4c02d7264.)

## Acceptance

- Editing room_words.json or a door model makes stale.py ask for a bake.
- A stamp change keeps `natural` and `slab`; `portal_of({}).keys()` equals `DoorLook.PORTAL_KEYS`.

## Validation

tests.test_bake_stale extended; contract test for the reach; a smoke on _carry_looks.

## Decisions and evidence

Source: storage-notes/reviews/fable-bake-review-2026-11-10.md findings 2, 3, 6. Owner P2.2; phase 1 (the bake process is checked before any new bake phase is trusted).

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: P2.2 stale inputs and portal keys; add the fast-path note to FEAT.223
Blockers / unverified: none

## Superseded 2026-12-11 by ADR 0273

Part 1 (stale.py not seeing data files the Godot steps read) is gone with stale.py (6826788b6d, ADR 0273; bake/needs.py is the one detector); part 2 (portal keys carried whole) is done: DoorLook.PORTAL_KEYS in tools/found_gd/edges/door_look.gd. Closed 2026-12-11 in the Track C triage.
