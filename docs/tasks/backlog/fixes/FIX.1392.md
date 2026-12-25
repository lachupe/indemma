---
id: "FIX.1392"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"scenario": "The village is seen two cells west of 5409, under the ledge; 5409's exits and sides are unchanged and no way or arrow leads to it"}
topic_plan: "self"
fast_check: "rule test: a gem only seen lays no way and no arrow"
deep_check: "bake, then pictures of mapedit739:5409:side:west"
stage: "in-progress"
branch: "fix/1392-seen-only-place-1224"
worktree: "mume3d-refix-c"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-c", "branch": "fix/1392-seen-only-place-1224", "started": "2026-12-24T18:17:49Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "0580f148a6", "verdict": "land", "check": ["test_socket_bed.py"], "source": "storage/topics/bugfixing-1224b/review-independent-1392.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1392 — A place that is only seen: a model in view of a room with no way to it
## Goal and scope

Request, the user's words:

- MAPEDIT.739, 2026-11-14, 5409 Ledge Overlooking a Settlement:
  > Hmm, room name suggests the hobbit settlement is down there, below. Place an icon of the hobbit village for it, 2 west of me
- MAPEDIT.739, 2026-11-20, at 5409:
  > Nope, no settlement placed. I know we even generated an icon!

Outcome:

Give a gem row a flag for "seen only": no approach and no exit. Then stand the village on (293,-82).

Area: gems. Priority: one place; the model is installed.

### Symptom

The village `mapedit_models_stoor_village_valley` is installed and stands nowhere. The cell two west of 5409, (293,-82), is free and lies about 10 under the ledge.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `approaches()` and `bed_room()` in `bake/sockets/socket_bed.py` (609, 641) always lay a way from the room a gem names. Here that would be a false way down.

## Acceptance

- Made-up case: a gem that is only seen lays no way and no arrow.
- The village is seen from 5409, whose exits and sides are unchanged.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
mapedit739:5409:side:west
```

## Decisions and evidence

- Map edits: MAPEDIT.739
- FIX.797 lists the ticket among its icons but does not give this.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Note 2026-12-24

Built on fix/1392-seen-only-place-1224 @ 0580f148a6, pushed, not handed over (no PLEASE LAND, no gate). Cause: every AWAY room of a gem got a way to the bed, and level and main room were read from those ways. Change: gem row flag seen_only (bake + GemSchema), gem.stoor-village at (293,-82) level -5.0 seen from 5409, gem block on the village piece (hand-written from its installed record, not measured from the model). UNRUN: all tests (incl. new SeenOnly in tests/test_socket_bed.py and rows in tests/fixtures/gems_rows.json), GDScript parse, gate, bake, pictures of mapedit739:5409:side:west. Steps (bake-rules part 8; bake.needs not run, cost unmeasured): step 5 wakes (gems_hand.json, bake/sockets) and what reads its output; bake/inputs/hand_layers.py changed, so steps whose code record holds it wake too. Expected equal: surface.json socket rows of all other gems, 5409's exits and sides. Expected to change: a new socket row and bed gem.stoor-village, land round (293,-82) and what is drawn from it. Once: nothing.

## Independent review 2026-12-25 · 0580f148a6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 0580f148a6
- verdict: land
- check: test_socket_bed.py
- source: storage/topics/bugfixing-1224b/review-independent-1392.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
