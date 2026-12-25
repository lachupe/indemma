---
id: "BAKE.148"
kind: "bake"
status: "open"
priority: "P3"
area: "fix"
renamed_from: ["FIX.1393"]
owner: "Bugfixing"
verification: {"scenario": "A wave list naming an unknown space gives one clear message before the bake and no crash"}
topic_plan: "self"
fast_check: "a rule test on a made-up wave list"
deep_check: "quick gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/1652-pond-under-cliff-1225"
worktree: "mume3d-bf-1652"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1652", "branch": "fix/1652-pond-under-cliff-1225", "started": "2026-12-25T18:18:18Z"}
---

# BAKE.148 — A space named in the cave shell's waves that no longer exists stops the bake
## Goal and scope

Request, the user's words:

- MAPEDIT.1212, 2026-11-25, 109529 Troll Burrow:
  > join northern and this instances! its one space

Outcome:

Report a listed name without a frame before the bake, and name it.

Area: cave shell. Priority: does not show today; joining spaces can trigger it.

### Symptom

The user's words ask for the two instances to be joined, which the map-edit package of 2026-12-21 does. Joining takes a name away that `data/cave_shell_waves.json` still lists.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `bake/cave_shell/rooms.py:790` reads `table["frames"][frame]` with no check for each listed name. No listed name is missing today.

## Acceptance

- Made-up case: a wave list with an unknown space gives one clear message and no crash.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
join:109529:orbit:180:0.9:60
```

## Decisions and evidence

- Map edits: MAPEDIT.1212
- The map-edit package of 2026-12-21 takes the joined spaces out of the list.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
