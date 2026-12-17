---
id: "FIX.1000"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1000 — 10037: the way up is drawn as a rock column with a timber slab and a plank frame floating in the air above it, from a record that reads hole although the room's words describe a massive rock with a steep face
## Goal and scope

The user, 2026-12-08, on `<storage>/fix969/redo/10037-side-90.png`: the way UP at room 10037 is drawn as a rock column with a timber slab on top and a thin plank frame FLOATING in the air above it, in an open field (no ceiling for a frame to sit in).

The record: the map (data/map/rooms/010.txt, room 10037) has `exit up` to 10353; the room's words describe "a massive blue rock juts up like a fortress through the ground... its face quite steep... lots of small holes burrowed in the ground here". The way is the climb of the rock (the diagnosis calls it a rope climb), but the record says kind `hole`, and the "holes burrowed in the ground" words read as a way down or no way at all: a reading of "holes" that made a hole way. To do:

1. Check the exit's direction and kind in the map and the reading against the room's words (is `hole` right for an up exit through a rock face?).
2. Find why an opening's frame is built with no ceiling to sit in, and why the rock column has no steps.
3. Make the climb of a rock face draw as what it is (a rock face with a way up), and never a frame in the air; the rule for every way up in open air.

Fact and owner: the kind of a way and its drawing, `vertical_ways` / the way records; the reading that names its kind (to be found: the words reading).

## Acceptance

- 10037's way up is drawn with nothing floating; a climb on a rock face reads as a climb.
- A rule: no opening's frame is drawn without a ceiling to hold it, on any map.

## Validation

The shots session's low side views of 10037 (north, east, west) after the fix; a rule test on the way records.

Named checks: a new test: test_no_frame_without_ceiling.py (to be written by the fix: no opening's frame is drawn without a ceiling to hold it, and a climb on a rock face draws as a rock face with a way up).

## Decisions and evidence

- Pictures: `<storage>/fix969/redo/10037-side-*.png`. Related: FIX.969 (its diagnosis: 10037 draws a rock column with a plank frame and no steps, the climb being a rope), FIX.795.

## Handoff / resume (2026-12-10, fix/flying-doors)

On main 2da5f9ba54 (10037-a/b.png): the way up (end record way "hole", up, in an open field) still draws a rock column with a timber slab on
top. Drawer: RoomWaysBuilder "climb"/"hole" up and WayMouth.climbing_rope(), which hangs the rope from the reach h with nothing over it in open
air. Not a side door piece; not changed in fix/flying-doors. Next: the rule "a way up with no ceiling over it draws no piece that hangs from one"
at way.kind / way.mouth, and the reading of "hole" for this rock climb.

## Capture

Capture rooms: 10037
Look from the north at the rock face with the way up, then from the east.
