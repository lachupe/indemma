---
id: "FEAT.351"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.351 — A third natural climbing look (roots in woods, e.g. Fangorn) for wordless tall faces
## Goal and scope

Filed from FIX.600 (decided by Fable, 2026-11-22; the user may overturn). A wordless tall climb (GroundWays.look_of()) is
today handholds or a cleft (LOOK_CRACK_SHARE 0.5). In woods (Fangorn: 11 of 20 ways were holds) a third natural look would
read better and spread the share: roots to climb by, where the pair's land is a wood.

## Acceptance

- A third natural climb look (e.g. "roots") chosen by the land (a wood) for wordless tall faces, drawn by GroundWayBuilder.
- tests/way_looks_smoke.gd RULES: no wild look over SHARE_MOST in any bucket; its WARNING list for wild looks shrinks.

## Validation

tests/way_looks_smoke.gd through tools/quick_gate.sh; a look at Fangorn's climbs after the landing bake.

## Decisions and evidence

FIX.600 Handoff 3. Needs a model or procedural piece for roots (check existing Meshy models first).

## Handoff / resume

Updated: 2026-11-22 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: Decide the look (procedural roots or a model) and the land test for "wood".
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
