---
id: "FIX.1372"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "8343 has rock on three sides and a fence with a gate on the north, without its hand line"}
topic_plan: "self"
fast_check: "Python rule test of the side pieces"
deep_check: "whole-map count before and after; pictures after the bake"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1372 — What a reading says about a side does not reach the side's pieces
## Goal and scope

Request, the user's words:

- MAPEDIT.792, 2026-11-14, 8343 Animal Pen:
  > there is this massive trees line in the south, which makes it completelly impossivle to see where the character is. Everythis is covered.
- MAPEDIT.792, 2026-11-17, at 8343:
  > why is there this row of trees in the first place? Desc of this room says - only granite
- MAPEDIT.941, 2026-11-17, 8343 Animal Pen:
  > make this rooms floor more even and if possible, as description suggests "enclosed ingranite"

Outcome:

A reading's side kind chooses the side's main kind, under a hand line and over the run's own.

Area: sides. Priority: readings that say cliff or fence lay bushes.

### Symptom

The readings of 8343 have said cliff on east, south and west and a fence with a gate on the north since MAPEDIT.91. The bake laid 16 thickets on the south and 21 on the north.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: the side pieces never read `side_kinds`. `bake/side_plan/side_hand.py:207-219` reads it only for cliffs onto the sea. The land letters do read it (`side_facts.py`, `closed_sides.py`).

## Acceptance

- Made-up case: a side read as cliff in a run of bushes lays rock.
- With the hand line `mapedit792-animal-pen-granite` dropped, 8343 has rock on three sides and a fence with a gate on the north.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture rooms: 8343

Capture lines:

```
m792:8343:orbit:0:0.6:30
m941:8343:orbit:40:0.9:30
```

## Decisions and evidence

- Map edits: MAPEDIT.792, MAPEDIT.941
- FIX.375, FIX.793.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Note 2026-12-24

Counted 2026-12-24: about 1076 sides have a reading that disagrees with their pieces (cliff 508, wood_edge 245, thorns 137, scree 77, bank 52, brush 44, fence 12, ruin_wall 1); over 450 of them are decided by the room's words, 8 by a hand edit, about 31 are city or building sides. Too wide for one rule without the user's look: waits. Findings: storage topics/bugfixing-1223/b5-1372-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: reading chooses main kind; needs the user's look (about 1076 sides). A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
