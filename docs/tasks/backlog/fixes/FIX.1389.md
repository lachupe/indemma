---
id: "FIX.1389"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A place word counts only in the pillars' own clause"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
landed: "5dd9771682bd 2026-12-22"
landed_work: "5dd9771682bd"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["props_smoke"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "5dd9771682bd 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1389 — The place words of another noun put the pillars in the middle of the room
## Goal and scope

Request, the user's words:

- MAPEDIT.269, 2026-10-31, 2088 The Underground Garden:
  > column should stand a bit to the sides, to let fps or fighting happen

Outcome:

Count a place word only in the pillars' own clause.

Area: props. Priority: one room known, set by hand.

### Symptom

2088 had six columns in a ring of about 3 round its middle. Its words put a sun "in the middle", not the pillars.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `read()` in `src/runtime/rooms/prop_arrangement.gd` looks for a place word in the whole sentence.

## Acceptance

- Made-up case: "pillars hold up a vault with a sun in the middle" puts no ring in the middle.
- 2088 without its hand row has no ring.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
lhun269:2088:orbit:0:0.6:26
```

## Decisions and evidence

- Map edits: MAPEDIT.269
- FEAT.145, part T7, asks the same for a fixture's side. Join it there if its worker agrees.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Handoff 2026-12-22

Built on fix/1389-pillar-place-words-1222 @ 5d55a34750, no bake input touched. The cause is proved, no longer only read: a Python port of read() over all rooms gives 2088 'centre' from the sun's clause; now it gives no place and the pillars stand at the quarter points. read() has no Python twin. Correction: 2088 has no hand row on main or found under its keys on the map-edit package branch, so none has to be removed. More than one room is touched: 21 rooms' things can draw differently (5 rooms of columns), listed and judged in <storage>/topics/stabilize-1221/plans3/FIX.1389.md. A fact row prop.arrangement is added. Not run: tests/props_smoke.gd (the made-up cases are in check_columns), the script itself in Godot, pictures of 2088, 17950 and 1637.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: props_smoke
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
