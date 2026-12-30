---
id: "MAPEDIT.229"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "d79937eab822a5dce88711f7051e3cb0"
requested_at: "2026-10-31T14:31:58Z"
landed: "0b5f16233bb8 2026-12-19"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "98eadd96-ad25-5797-8023-ee0843e66119", "House kit", "Tickets Verification"]
stage: "in-progress"
branch: "feat/way-station-229-1224"
worktree: "mume3d-way-station-229"
stage_note: "Reading: the house stands OUTSIDE, in the north-west corner of the Wagon Trail 113719 (the request's display position 83,-66 is that cell; its text: 'An old way station butts up against the steep hillside to the northwest'); west door to 113720, north door to 113722"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-way-station-229", "branch": "feat/way-station-229-1224", "started": "2026-12-24T20:08:25Z"}
track: "House kit track"
---

# MAPEDIT.229 — actually if possible place like L shaped house in the norther west corner of the room? wide one west

## Request and captured context

```json
{
  "context": {
    "current_room": "113720",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113720"
  },
  "created_at": "2026-10-31T14:31:58Z",
  "description": "actually if possible place like L shaped house in the norther west corner of the room? wide one west side and north sides are entrances, house takes W NW and N sides of the room. Wide in west and north side, but not taking too much of the room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d79937eab822a5dce88711f7051e3cb0",
  "rooms": [
    {
      "authored": {
        "centre": [
          79.0,
          -67.0
        ],
        "frame": "space:way-station-of-tower-hills",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          83.0,
          -66.0,
          2.11277174949646
        ]
      },
      "key": "fp:6fb02c17e29a",
      "map_id": "113720",
      "mmapper_cell": [
        79,
        -67,
        -1
      ],
      "name": "Way Station's Stable"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_tower_hills.json. The way station's house on the Wagon Trail 113719's cell; the L-shaped model is FEAT.172. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> This is an instance, but there is no L letter house, there is one house IN THE FUCKING MIDDLE of the room. Generate a model, place it properly

Model request: `building:gamma-house-way-station` (new, P1; see FEAT.172) in docs/model-requests.md (2026-11-15)

## Worker me1115b 2026-11-15 (branch mapedit/me1115b)

Not fixed: needs the new model building:gamma-house-way-station (docs/model-requests.md, 2026-11-15, Meshy). Nothing installed is an L, and joining two wings needs code. The spec already puts the instance's way in at the north-west of the Wagon Trail cell 113719 (83,-66) as one 1 x 1 box; when the model exists set `model` on space:way-station-of-tower-hills and size the portal to the L. Picture before: one small box house in the middle of the cell.

Capture rooms: 113720

## Acceptance 2026-11-28: broken

The user's words (tools/accept.py, 2026-11-28-1321.json):

> Still, the L-wagon model, which was generated like a few timesd already, is still not in use. The room rocks a single default hut-building, for some reason. Please, contact fable to find out why this is such a problem, why manual assigning of models to a room with proper position is so complicated?

## Triage 2026-11-30

Verdict c (failed verification, still open): No commit; acceptance 2026-11-28 broken: the L-shaped way-station model is still not in use, a single default hut stands (model request building:gamma-house-way-station, FEAT.172/393). Same place as FIX.527. Owner: other: building models/instances. Table: docs/tasks/triage-stale-1130.md.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: room 113720 is still the single default stable barn filling the room (cobblestone floor, stalls and trough in 113720-close.png and 113720-overview.png); no L-shaped house stands in the north-west corner. The west side is a closed stall wall (113720-side-west.png), not an entrance, and the only roofed buildings sit beside the stable to the north/east (113720-play-north.png, 113720-play-west.png), not an L-shaped house taking the W/NW/N sides.

Look at: room 113720, the north-west corner and west side (113720-overview.png, 113720-side-west.png)

Pictures:
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.229/113720-play-west.png
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.229/113720-play-north.png
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.229/113720-side-west.png
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.229/113720-side-north.png
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.229/113720-overview.png
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.229/113720-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: 113720 is one stable building filling the room. No L-shaped house takes the west and north sides, and the west side is a closed stall wall, not an entrance.

## Note 2026-12-24

Refix on mapedit/refix-e-1224 @ c159384002. User: "L shaped house in the norther west corner of the room", "wide one west side and north sides are entrances", "house takes W NW and N sides", "not taking too much of the room". Cause: the L model was never placed (gem fit refuses Way_Station_Gamma); the north way drew one default house and the west way was held at look none. The room with north and west entrances is Wagon Trail 113719, not the stable 113720. Cells: N of 113719 = long farmhouse, held west, door = way to 113722; W = long thatched house, held north, door = way to 113720; NW = the two meet at the corner only (two models, not one L mesh; no notch filled); centre, E, S = nothing. Exits unchanged. Unchecked: Godot, tests, gate, bake, screenshots, the place_by_hand Godot probe; whether the wings are slid or shrunk by the land. Picture: from 113719, a long house along the north and along the west, each with its door to the road.

## Sent to House kit, 2026-12-24

The user to the verification session, when asked where the house should stand: "Send the L shaped house ticket to house kit session!" The ticket stays open and is House kit's. Branch mapedit/refix-e-1224 @ c159384002 built two long houses beside 113719, not in the north-west corner of 113720 as the request says: do not take it for MAPEDIT.229. The same commit holds the MAPEDIT.1273 barn.

## Note 2026-12-24

House kit (board 2b5255a39673) reads the place as the north-west corner of 113719: the request was made viewing 113720, but its display position 83,-66 is 113719's cell. This corrects the verification session's 'not beside 113719' above; House kit decides.

## House kit, 2026-12-24: built, not shown yet, parked

feat/way-station-229-1224 @ d595fa46b3. The L-shaped house is built as parts and looks right in Blender; in the one picture run the game refused the plan (it took the drystone wall's height for the stable door's) and the old house still stood. The cure is written but has not run. First job when the outdoor places' turn comes (the user's order of places): building_fronts_smoke, new pictures, gate frame, boulders, walking through both doors 113720 and 113722; then review and a bake.

## House kit check 2026-12-30

Stays open: d595fa46b3 is not on main.
