---
id: "FIX.1095"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The east rock door fits the falls in 12353 and the pictured West-gate in 14967 retains its opening and face."}
topic_plan: "self"
fast_check: "Run rock_door_size_smoke for doorway bounds and pictured West-gate dimensions."
deep_check: "Run way_object_smoke and inspect whole-room east-facing views in 12353 and 14967 with found doors visible."
landed: "9ca51ad1bf29 2026-12-15"
stage: "shots"
branch: "coord/1095-1215"
stage_note: "Coordinator \u00b7 identify builder with ticket_review.py attribute FIX.1095 --session=ID \u00b7 Verifier \u00b7 visual \u00b7 The east rock door fits the falls in 12353 and the pictured West-gate in 14967 retains its opening and face. \u00b7 capture --queue"
implementers: ["1fad1507-6854-5983-b851-e93746d39bdd", "coordinator-1417f3c6c2d2"]
---

# FIX.1095 — A found rock door's face is sized from the West-gate, not its own doorway (12353 Glanduin falls, MAPEDIT.465)
## Goal and scope

The user, 2026-12-11, of the picture `<storage>/mapedit-shots-1211/eregion/b1/MAPEDIT.465/12353-play-north.png`: "the entrance to
the Glanduin falls (MAPEDIT.465, room 12353) looks about 4 times too big. This likely is a regression, that happened after bake
changes. Worth looking into"

The slab is the found look of the secret door 12353 east -> 119476 (found_leaf "rock" -> WayLid.FOUND_AS "rockdoor" ->
WayInlayLook). The face was built from the West-gate of Moria's constants (OPENING 4.4 x 5.9, rim 0.6 + 3 + 1.1 each side, depth up
to 14) whatever the door's own doorway (here 2.75 x 3.4): 13.8 wide, 8.7 tall, 13 times the doorway's area. A found rock door's face
is now sized from its own doorway (the row's leaf.size); the pictured West-gate (14967 east, MAPEDIT.148) keeps its picture's opening
and its door_sizes scale. Paths: src/runtime/rooms/way_looks/inlay_look.gd, way_looks.gd.

Fact and owner: way.side_opening (bake/edges/way_opening.py:fitted_leaf) owns the doorway; WayInlayLook is a reader.

## Acceptance

- A found rock door's face stays within its doorway plus twice its height wide, twice its height tall, three times deep
  (tests/rock_door_size_smoke.gd, over door sizes and land shapes).
- The West-gate's face and opening unchanged.
- 12353's found door reads as a door in the rock about its doorway's size (8.2 wide, 5.2 tall incl. 0.5 sunk, was 13.8 x 8.7).

## Validation

Capture rooms: 12353, 14967

tests/rock_door_size_smoke.gd; quick_gate. Look at 12353 in the next package's shots.

## Decisions and evidence

- Regression in what shows, since ac44eca896 (2026-12-09): WayObject.is_found() became DiscoveryPolicy.row_known(), true for every
  secret while discovery is off (captures, mapedit shots), so all 153 found_leaf "rock" doors now show the face. The oversized face
  itself dates from before 2026-12-01 (InlayDoor). The baked row is unchanged since 12-04.
- Changes: every found_leaf "rock" door (153 rows) when shown found, and the three unpictured inlay/rockdoor rows (113001 west, 943 west,
  15279 east: 2.2 x 2.95 at scale 0.5 before, their own doorway now).
- Related: FIX.483 (grey slab door too big) and FIX.526 (Moria-gate stone as every rock-wall way in); neither records a user decision on
  the found rock door's size. Findings: `<storage>/hunt/falls-rockdoor-1211.md`.

## Handoff / resume

Updated: 2026-12-11 (Europe/Berlin)
Commit: branch fix/falls-rockdoor-size
Implemented: WayInlayLook.opening_of/scale_of/face_of; the rock door's rim and reach scale by its doorway's height
Validation: rock_door_size_smoke, way_object_smoke pass; quick_gate below
Next action: land; look at 12353 in the package's shots
Blockers / unverified: no capture taken (workers do not capture during a package)
