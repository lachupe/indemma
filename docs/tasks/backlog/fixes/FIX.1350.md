---
id: "FIX.1350"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "A side closed by a drop carries a standing course that reads closed from the room"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1350-drop-rim-1222"
worktree: "mume3d-f1350"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1350", "branch": "fix/1350-drop-rim-1222", "started": "2026-12-22T01:32:36Z"}
---

# FIX.1350 — A side closed by a drop looks open from above: give its rim a standing course
## Goal and scope

Request, the user's words:

- MAPEDIT.1063, 2026-11-19, 107778 Rocky Hills:
  > totally missing the door and blocked exit here. rocks are not representing enough
- MAPEDIT.1063, 2026-11-20, at 107778:
  > Still the same

Outcome:

A side closed by a drop carries a standing course on its rim only where the upper room's own words or a hand line say that a standing thing
shuts it. Every other drop stays bare: the user accepted that look for FIX.296 on 2026-10-25 ("Looks good", after "I am still seeing a lot of
rock-lines ... on the edge of a cliff or high hill"), and ADR 0499 puts a blocker the words name before the land.

Area: sides. Priority: asked again on 2026-11-20, and hand lines cannot cure it.

### Symptom

- Tops over the room's floor at 1.0, on five sides that a hand line closes with a drop: 113176 north 0%, 118729 east 0%, 11781 west 0%, 118729 west 68%, 5245 south 62%.
- 107778 west is closed 18% at 1.0. The room stands at 14.7 and 108861 across at 10.0.
- 14517 north (MAPEDIT.979) is no drop and moved to FIX.375 on 2026-12-22: the land rises beyond the line, and only 6% of it steps down.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the bake's report: the hand cliff on 107778 west was `turned` into a drop of 4.85 by `lay_on()` in `bake/planes/word_cliffs.py`.
- Proven on made-up ground (2026-12-22): the course was laid across the band whatever the land does, so it stood down the drop, and `closes()` measured each piece from its own foot, so a rock at the foot of the drop closed the side. The first reading (nothing is laid) was wrong.
- The north door of 107778 is not covered by this cause. FIX.794 is its likely owner.

## Acceptance

- Made-up case: a closed side with a drop of 5 has a course on its rim that reads closed at eye height from the room's floor.
- 107778 west reads closed from the room.
- The share of closed sides with a drop that read closed is printed before and after.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
m1063:107778:side:west
m234:113176:side:north
n118012:118012:side:north
bare16016:16016:side:south
```

## Decisions and evidence

- Map edits: MAPEDIT.1063 (MAPEDIT.979 moved to FIX.375)
- FIX.375 (closed sides that look open; its cause is another one, the low course).

### An edit not to apply

A down cliff for 14517 north was dropped from `<storage>/mapedit-batch/1221/wave2/sides-rest/rows.py`; its text is in that folder's `verdicts.tsv` and `review/REVIEW.md`. It belongs to MAPEDIT.979, now with FIX.375, and is not needed: 14517 north is no drop. It also pulls 14537 down.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Handoff 2026-12-22

Built on fix/1350-drop-rim-1222 @ 0cfe66071e, base 5527da52b4; not baked. 69 sides get a course on the rim (56 or so by words, the rest by hand lines; list: <storage>/topics/stabilize-1221/plans2/FIX.1350-result.tsv). Laid by the stage's code on the shipped world, older than the branch's base: 107778 west 38% -> 100% closed at 1.0 over the floor, 113176 north 0% -> 66%, 118012 north 0% -> 69%, 5245 south 62% -> 94%. Over the 69: none read closed (90%) before, 32 after; 50 were under half, 4 after. Left as they are because the land falls inside the room before the rim's reach: 11781 west, 2162 east, 20288 west (land stage). Not covered: 113774 north (a chasm under a rope bridge; the user complained of boulders there, MAPEDIT.233). Open: baked props do not read the side courses; in the 69 rooms 29 of 75 prop places meet a rim piece, 10 met the old course. Next: bake step 7s, then pictures by the capture lines.
