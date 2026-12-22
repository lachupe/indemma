---
id: "FIX.649"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
proven: "470966baa114 2026-12-11 rules_build_smoke"
closed: "2026-12-12"
---

# FIX.649 — Fish Farm 17240 on the River by its words: a building its words put on the water (design; rules_build_smoke, portal on water)
## Goal and scope

Design question: a building its words put on the water. Fish Farm (17240, INDOORS, (187, -63)), entered north from A Landing (17243): "a wooden structure very much like a small shed has been built on the River itself"; its model (Small_Shed, FEAT.271 Shire wave) stands on the river, as its words say. rules_build_smoke's "No portal model stands on water" lists it.

## Acceptance

- A rule decides when a building may stand on water (its words put it there: built on the river, a pier, a boathouse), read by the bake and the check through one function; or the Fish Farm moves to the bank.
- The KNOWN FIX.649 line and its entry in the smoke's known list are gone.

## Validation

Godot smoke `rules_build_smoke` (tests/run_all.sh --out=DIR rules_build_smoke): the KNOWN FIX.649 line gone, then the check made hard again (drop its entry from the smoke's known list, or restore the `check`).

## Decisions and evidence

Red on main at least since f59d87233 (storage/tmp/smokes-main-1125) and on the new map. A named exception in the test would be a per-room hack; the question is the rule: "a building its words put on the water". Needs the user's or Fable's call. Made report-only on 2026-11-25 (the user: exact checks that block landings become warnings).

## Handoff / resume

Updated: 2026-11-25 (Europe)
Commit: fix/map1125-gate (the check made report-only)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet; the check reports KNOWN FIX.649
Validation: none
Next action: find the cause and fix it
Blockers / unverified: the design call
