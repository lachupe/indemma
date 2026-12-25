---
id: "FIX.1391"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"visual": "After a bake the gates at 111338 west and 112245 east open with their doors and the Blackened Outpost keeps its two"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_gem_leaves"
deep_check: "bake, then pictures of 112245 east and 111338 west"
stage: "in-progress"
branch: "fix/1391-second-gates-1224"
worktree: "mume3d-refix-c"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-c", "branch": "fix/1391-second-gates-1224", "started": "2026-12-24T18:12:12Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "d7a12cc9cc", "verdict": "land", "check": ["test_gem_leaves.py"], "source": "storage/topics/bugfixing-1224b/review-independent-1391.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1391 — The gates of a building model used at a second place never open
## Goal and scope

Request, the user's words:

- MAPEDIT.1071, 2026-11-19, 112245 Shrouded Forest:
  > east needs one proper icon, ocish camp icon likely
- MAPEDIT.1071, 2026-11-20, at 112245:
  > There are just two nice gates, but no camp icon or so in the room to the east!

Outcome:

Name a piece's openings by the model (front gate, back gate) and tie each gem's exits to them.

Area: gems / doors. Priority: the map-edit package of 2026-12-21 stands such a camp.

### Symptom

The camp `gem.orkish-outpost` is laid, but its list of leaves is empty. The gates at 111338 west and 112245 east stay shut.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: the piece keeps its openings under the rooms of its first place, "111503 east" and "111659 west" (`data/props/imported_pieces.json:7609,7634`). `leaves_of()` in `bake/sockets/socket_bed.py` matches by those keys.

## Acceptance

- Made-up case: a second gem with the same piece gets its leaves.
- `gem.orkish-outpost` has two leaves, each opening with its door. `gem.blackened-outpost` keeps its two.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
m1071:112245:side:east
```

## Decisions and evidence

- Map edits: MAPEDIT.1071
- FEAT.324 (movable door leaves).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Rooms to capture

Capture rooms: 112245, 111338

## Fix pushed, unrun

Branch fix/1391-second-gates-1224 @ d7a12cc9cc, not landed. Cause: gem.leaves.openings was keyed by the exit keys of the row the model was cut for, so socket_bed.leaves_of() gave a second row of the same piece no leaves. Change: openings keyed by the model's door name; socket_bed.door_for() (moved from tools/gem_leaves.py) ties each shut exit to the door it passes; gem_leaves.py cuts the doors of every land row of a piece; house_models.py writes the same key; 38 keys renamed in imported_pieces.json, values unchanged. Not run: tests (tests/test_gem_leaves.py rewritten, never executed), gate, bake, bake.needs, screenshots; only an ast parse. Bake rules part 8: steps woken, from step_contract's read lists of imported_pieces.json: 2 2p props 3l 3 3r 5 8y 10 (cost unmeasured). Outputs to stay equal: leaves of every row that had them, including gem.blackened-outpost's two. Outputs that change: gem.orkish-outpost gets two leaves (111338 west front gate, 112245 east back gate) in its socket row and way records. Mappings were checked by hand against the data, not by running the solver. Known limit: node names still carry the first row's exits, so gem_spec's leaf check row would report FAIL for a second place (names need a Blender re-cut to change).

## Independent review 2026-12-25 · d7a12cc9cc · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: d7a12cc9cc
- verdict: land
- check: test_gem_leaves.py
- source: storage/topics/bugfixing-1224b/review-independent-1391.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
