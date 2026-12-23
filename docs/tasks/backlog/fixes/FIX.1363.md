---
id: "FIX.1363"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A hand entrance without a door is an open mouth though the map hides its door"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
landed: "76766a4e4085 2026-12-22"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_hand_open_entrance.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "76766a4e4085 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1363 — A hand's open cave mouth stays covered with boulders when the map hides its door
## Goal and scope

Request, the user's words:

- MAPEDIT.620, 2026-11-13, 116953 Fast Flowing River:
  > place some sort of entrance with crack type entrance in the NORTH WEST corner of the room. Keep the water under the bridge, it is great
- MAPEDIT.620, 2026-11-14, at 116953:
  > Still no entrance. The entrance should be in THIS room, like in the norther western corner. Very small.
- MAPEDIT.620, 2026-11-20, at 116953:
  > In this listeral room, norther western corner should have a small entrance to the dungeon. Open cave.

Outcome:

A hand entrance row with `door: none` lifts cover, secret and leaf from its outer face. That row of 116953 then gets `door: none`.

Area: ways / cave mouths. Priority: asked again three times.

### Symptom

The mouth is in the data in the north-west corner of 116953. The river side of 116952:east|116953:west is `covered: true` with five rocks, `secret: true` and a boulder leaf.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: the hidden cover and the boulder leaf.
- Read: `bake/edges/doors.py:436` sets the cover from the map's HIDDEN flag, and the hand row's `door` is not asked there.
- Read: `boundaries: none` does not fit. `doors.py:540` and `bake/edges/kinds.py` then make the edge open before it can be drawn, and the portal goes.

## Acceptance

- Made-up case: a hidden door with a hand entrance `door: none` is an open mouth from outside. Without the hand row it stays hidden.
- 116953 shows a small open crack in its north-west corner.
- The water under the bridge is unchanged.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
river-crack:116953:orbit:315:0.6:16
```

## Decisions and evidence

- Map edits: MAPEDIT.620
- FIX.1199 (the look of a hidden door's cover).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Handoff 2026-12-22

Built on fix/1363-hand-open-mouth-1222 @ 4e78c373e3; not baked, not seen in Godot. Corrections to the text above: - The hand line of 116953 in data/overlays/instances_hand.json says `door: hidden`, not nothing. It must become `door: none` (Mapedits); without that line nothing changes. - The edge step read no hand entrance's `door` at all, so the cause is wider than the cover in `doors.py`. The boulder leaf hangs on the river face too, because the two rooms are in two frames; it shut the mouth even with Discovery off. - `secret` is not lifted from the way row. That field is the game's one answer for discovery, exits, paths and the map (fact way.secret), so the exit stays an unfound secret with a door until found. Rule (fact way.hand_open): a face whose hand entrance says `door: none` has no cover, no leaf and no unfound closure; the other face keeps the leaf. Both faces open where the two rooms are in one frame. Checked: rule tests in tests/test_hand_open_entrance.py; the edge step run read-only on the real map: of 23 hand entrances on a compass side only 116953 west changes with the new line. From inside (116952) nothing changes: the doorway with its boulder, shut or open as MUME says. Next: the hand line, tests/way_object_smoke.gd and tests/way_object_rows_smoke.gd, the bake, then the picture river-crack.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_hand_open_entrance.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
