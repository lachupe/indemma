---
id: "FEAT.799"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Moria Orc Quarters (Claude Sonnet)"
verification: {"judgement": "an independent review reads each dressed room against its words and matched pictures show throne, forge, barracks and pit"}
topic_plan: "self"
fast_check: "tests/test_overlay_check.py"
deep_check: "independent review and pictures after the bake"
implementers: ["01a2bd47-5ffd-7e30-b947-3a9dff311031", "Moria Orc Quarters (Claude Sonnet)", "Orcish caves house kit", "a80945aa-f17b-526d-8a11-8388f20be118", "e63ceaa6-1f9f-480e-ab2a-da308f886f14"]
stage: "in-progress"
branch: "review/moria-orcs-1230"
worktree: "mume3d-moria-orcs-1230"
stage_note: "User reassigned the retired Orcish caves kit work to regular Claude workers. Verify the 85-room package at 79f84d8b48 on main and assess dining hall and west outpost. Moria Crossroads coordinates."
assignment: {"session": "e63ceaa6-1f9f-480e-ab2a-da308f886f14", "name": "Moria Orc Quarters (Claude Sonnet)", "machine": "archalpha", "worktree": "mume3d-moria-orcs-1230", "branch": "review/moria-orcs-1230", "started": "2026-12-30T17:22:27Z"}
---

# FEAT.799 — Moria's orc quarters are dressed as their words say: Durghash stronghold, prison, Burzruth, Uruk-Moragog, Black Chasm
## Goal and scope

Request: the user, 2026-12-26: "Implement next sections, start work on further orcish locations accross the map. / Build the list and start"; "Check places where orc mobs are known to be, just in case."
Outcome: the orc rooms of Moria hold what their words name, district by district; first the Durghash stronghold (43 rooms). Hand rows of props only: no layout, wall kit or rock change.
Depends on: FEAT.776 (orc models). Child of FEAT.302.
Constraints: ADR 0083, 0504; hidden rooms and doors stay hidden; Moria stays dwarven under the orcs.

Fact and owner: data/overlays/readings.json, hand rows; no new fact.

## Acceptance

- Each dressed room shows what its words name, and nothing the words do not name.
- The throne, forge, barracks and pit are recognised at a glance in pictures after the bake.

## Validation

test_overlay_check.py, test_readings_*.py, test_hand_*.py; pictures after the bake; an independent review.

## Decisions and evidence

Study with corrections: indemma-knowledge readings/orc-caves-2026-12-25/moria-orcs.md.

## Handoff / resume

Updated: 2026-12-26 CET
Implemented: study; first package in work
Next action: proofread the first package

## Work

26 December: study proofread; stronghold package started on feat/orc-moria-799-1226.

## Durghash stronghold dressed (12-26)

feat/orc-moria-799-1226 @ f7b4987f3c3f79219e43f63f49759004f76b5074: 34 rooms, about 157 hand rows, proofread; not baked or seen yet. No model for: red granite throne with black dais, wall spikes of the battle pit, black Red Eye curtain. Next: Durghash garrison and prison (37084-37101), then Burzruth-Moragog and the kitchen, Black Chasm, barracks, militia.

## Prison and Burzruth halls dressed (12-26)

feat/orc-moria-799-1226 @ 1a8e4a26f6: garrison and prison (6 rooms, 26 rows), Burzruth and Uruk-Moragog halls, outpost, kitchen and barracks (20 rooms, 79 rows), proofread; not baked or seen. Orc corpses are stand-ins: the two cloaked face-down human bodies. Model candidates (paid, ask the user first): dead orc, scalp trellis, basin of organs, red granite throne, wall spikes. Black Chasm, Red Avenue barracks and militia run on feat/orc-moria-2-799-1226.

## All main districts dressed (12-26)

Moria's Durghash stronghold, garrison and prison, Burzruth and Uruk-Moragog halls, Black Chasm, Royal Way, barracks and militia: 85 rooms with changes, all merged into feat/orc-places-776-1226 @ 79f84d8b48 (one hand-over with FEAT.776). 418 dressing tests pass there. Under review; not baked or seen. Optional rest: the dark-orc dining hall (37815-37836), the west Durghash outpost (38097-38115).
