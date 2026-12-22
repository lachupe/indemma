---
id: "FIX.117"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.117"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1493-1506"
closed: "2026-11-02"
---

# FIX.117 A model over a miniature's own rooms: the Prancing Pony's, and better rocks

## Current triage

Pony entrance model porch offset and cave model selection remain; model centered intentionally to avoid stable overlap.

Evidence: ["TODO.md:1493 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1493–1506

- **FIX.117 A model over a miniature's own rooms: the Prancing Pony's, and better rocks** (F M · U H · I M · C M) *the
  user, 2026-10-08: "Can we get something nice to the prancing pony inn? Either make it an instance and place some
  nice render right there where it is, or somehow place the render, but hide it when people enter it, as a
  miniature? Do we even have such a mode? (if yes, we should replace or create better rocks instead)"*. The mode did
  not exist for a model file (a lid and a rock cap did it with generated shapes). **Built on branch `looks`:** a
  miniature's hand `model` stands over its own rooms and the Pony has its model (Built 2026-10-08, branch looks); history in docs/history/todo-done-2026-10.md
  **Left:** (a) the porch is about 9.6 units west of the door room's door (the model's door 1.1 east of the middle, the
  door room 117079 the east column, 10.7 east): the model is kept centred, since moved east it would stand in the
  Towering Stable (117613); the body steps towards the wall east of the porch and the model comes off as it enters.
  A model with its porch in the east third, or the inn's rooms laid out again under this one, would close it; at
  play zoom (21) from the street only the inn's foot is in view; (b) the ground behind the inn (14 deep, where its north rooms are) is a plain plate of the street's colour; (c) rocks: the 102 rock caps (18 with a door) are generated per place from its cells and mouths
  (`RockMass.build()`); a cave miniature given a `model` already takes it in place of its cap, so better rocks are a
  few rock-hill models with a mouth, by footprint (1 x 1, 2 x 1, 2 x 2 cells), and a rule or hand entries that choose
  and turn them to the place's way in; odd shapes and several mouths keep the generated cap. Not built.

## Handoff

### 2026-10-15 night-places (branch night/places): what is there now; all three parts want the user

Checked, nothing changed. The Pony's model stands as built: house:mume:15496063 in data/overlays/spaces.json, `model`
res://assets/town/meshy-mannish/Prancing_Pony_Inn.glb, no shift, centred over its five rooms.
- (a) the porch: a hand's `model_shift` exists since this record was written (tools/found_gd/layout/layout_placement.gd:451,
  src/runtime/world/local_space_root.gd:821; the Bree East Gate's tower uses [4, 0]), so the model can be moved east towards
  the door room without code. As written in (a), the whole 9.6 east puts the model into the Towering Stable (117613);
  a part of it moves the porch only part of the way. The user's call: shift (and how far, overlap accepted or not),
  another model with its porch in its east third, or the inn's rooms laid out again under this one.
- (b) the ground behind the inn: what it should be is not said (a yard, a garden, the street's ground with its dressing,
  or the model's footprint left bare).
- (c) better rocks: new rock-hill models with a mouth (1x1, 2x1, 2x2) are assets to make (Meshy) and a rule or hand
  entries to choose and turn them; nothing to build until they exist.

### 2026-10-15, night run (night-places2, branch `fix/places2`): (a) the rooms laid again under the kept model

The user, 2026-10-15: "I would like to keep the model and re-lay the rooms if needed and makes sense."

Done (commit 56a9c6501): tools/place_by_hand/prancing_pony.json, applied with tools/place_by_hand.py (hand
`position`/`size` lines in data/overlays/spaces.json, in the inn's own frame `house:mume:15496063`, each evidence
ending "(tools/place_by_hand.py, prancing-pony)"; undo: drop those lines, or remove the spec's rooms and apply again).
The model, its footprint (32 x 32, fitted) and its place are unchanged; the Towering Stable (117613) is clear.

| room | was (own frame) | now (own frame, middle, size) | drawn in Bree (middle, width) |
|---|---|---|---|
| 117079 Prancing Pony Inn (door room) | 244, -109 | 243.1, -109; 1.0 x 1 | 243.567, 0.667 (was 244.167) |
| 117610 The Prancing Pony Lounge | 243, -109 | 242.35, -109; 0.5 x 1 | 243.067, 0.333 |
| 117612 Game Room | 242, -109 | 241.8, -109; 0.6 x 1 | 242.7, 0.4 |
| 117611 The Common Room | 243, -108 | 242.05, -108; 1.1 x 1 | 242.867, 0.733 |
| 117080 Lodging Foyer | 244, -108 | 243.55, -108; 1.9 x 1 | 243.867, 1.267 |

Every exit keeps its direction and meets (place_by_hand.py check: "stale lines and exits that do not meet: 0"): the
door room north of the Sign (117078), the Foyer north of it, the Lounge west of it, the Game Room west of the Lounge,
the Common Room north of the Lounge. The model's door (1.1 east of its middle) is at 243.569 in Bree's cells: the door
room's middle is under it. The way in from the street crosses the stretch the two rooms' sides share
(MapLayout.way_crossing(): 243.5 to 243.9), about 2 units east of the porch (was 9.6). It cannot come closer
without a narrower doorway: the Sign's side starts at 243.5, the model's middle. The bottom row's east end (drawn
243.9 to 244.5, beside the stable) holds no room; it is under the model's east end and its ground plate.
Test: tests/space_shell_smoke.gd checks the door room's middle is within 1.0 of the model's door and the way in within
3.0 of it.
The Lounge and the Game Room carry a room `scale` of 1.0 in the inn's frame (commit 2, the spec's `fields`): narrowed,
their contents and the body would have been drawn smaller than in the inn's other rooms (a room's default scale is
the root of its area), so the body keeps two thirds through the whole inn. Tests that held the old layout follow it:
tests/local_spaces_smoke.gd holds each row a cell deep in Bree (was: every room two thirds wide);
tests/body_scale_smoke.gd takes the crossing of the shared side as the door where the straight way already goes
through it (the walker then adds no door point; the size still changes there).

(b) checked, unchanged: the model is 18 deep on the 32-deep footprint; the back row (Foyer, Common Room) stands mostly
behind it on the plain plate of the street's ground. Closing it needs the rooms in 18 deep, which the fit (whole
cells) does not give: a hand `footprint` of 32 x 18 would shrink the rooms to scale 0.56 (1.69 cells wide, narrower
than the model); or a deeper model. Still the user's: what the ground behind the inn should be.
(c) left as asked.

Status needs-verification. Look at: from the Sign of the Prancing Pony Inn (117078), walk north: the body goes in at
the porch (the model's door, a little east of its middle), the model comes off, the door room is the middle one, the
Lounge and the Game Room to its west, the Foyer and the Common Room behind. Check the Towering Stable (117613) east
is clear of the inn.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
