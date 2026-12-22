---
id: "MAPEDIT.162"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.162"
owner: "unassigned"
request_id: "83f0ea202eb0660d78d547fcb6a5d059"
requested_at: "2026-10-28T21:50:48Z"
closed: "2026-11-18"
---

# MAPEDIT.162 — Bluemountains gate should be part of the ridge to the west, i guess the ridge should be closer

## Request and captured context

```json
{
  "context": {
    "current_room": "86",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "86"
  },
  "created_at": "2026-10-28T21:50:48Z",
  "description": "Bluemountains gate should be part of the ridge to the west, i guess the ridge should be closer",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "83f0ea202eb0660d78d547fcb6a5d059",
  "rooms": [
    {
      "authored": {
        "centre": [
          32.0,
          -45.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          32.0,
          -45.0,
          10.6487770080566
        ]
      },
      "key": "mume:9349375",
      "map_id": "86",
      "mmapper_cell": [
        32,
        -45,
        0
      ],
      "name": "Marble Staircase"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

## Triage (2026-10-28)

Rooms: Marble Staircase, map id 86, key mume:9349375, cell (32,-45,0). It is the front room of space:the-dwarven-halls-of-the-blue-mountains (front "mume:9349375 west", instance, base (31,-45,0), icon town, model Blue_Mountains_Hold.glb, 124 rooms). Not a legend home.
Request reading: the "Bluemountains gate" (the instance's mouth/Portal on this room's west side) should be part of the ridge to the west, and "i guess the ridge should be closer": the gate stands apart from the ridge; pull the ridge (massif/land to the west) toward the gate, or the gate toward the ridge, so the entrance reads as cut into it. Needs a look at the capture first, since either the ridge or the portal may move. Entrance involved: link FEAT.141 (exits umbrella). Also see the ridge/massif data in data/overlays/massifs.json and land_hand.json. Own scope if it needs land (bake), else batch.

Batch: MAPEDIT.160, 161, 163, 164 and 162 are one place (the Blue Mountains gate, cells x 23..32, y -48..-44), one worktree/spec if processed; MAPEDIT.159 is a look and goes with FEAT.144/145.

Outcome / batch / undo / visual acceptance: pending.

Outcome (2026-10-29): a hand summit LH.4 in data/overlays/land_hand.json (centre 28,-45, radius 3, height 32, steep toward east 1.6) raises a ridge right behind the gate of the Dwarven Halls (west of 86, over the hold's front) so the mouth reads as cut into it. It shows ONLY after the next release bake; height and place are a first estimate (86's floor is 10.6, about 21 under the crest), to be tuned at the look. The gate model and portal did not move. Undo: drop LH.4 from land_hand.json. Look at: after the release bake, the gate against the ridge to its west. Batch: branch mapedit/batch-160-164 (one Blue Mountains batch, 2026-10-29, the user's choice "one batch, my read"; specs tools/place_by_hand/mapedit160_164_blue_mountains.json and mapedit161_halls_passage.json; land_hand.json LH.4). Visual acceptance: pending.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): reject. mountains are too narrow on the west side, mountain south is still a sandy one. The entrance left a huge gray smearing clay like thing up to the mountain top, from the entrance to the top. I havent seen the entrance on the screenshot either. There seems to be some systematic issue with this - add a fake room if needed?

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): gate and ridge: five more hand summits LH.40-44 (data/overlays/land_hand.json) deepen the range behind the gate west, south-west, north-west and north (joining the mountains north of the Nan Duin), so the ridge is no thin wall on the west; blue slate rock spots RH.10-12 (rock_hand.json) over its flank and the south mountain (the "sandy" south); the hold model of the gate is capped (model_height 12 in mapedit161_halls_passage.json) so it no longer stands as a grey slab climbing the mountain face (the user's "gray smearing clay like thing"). Summits show only after the next release bake; the rock spots and the model cap are read at load. Undo: drop LH.40-44, RH.10-12 and the model_height line. Left: the entrance itself as a carved gate cut into the rock face (a model/openings track: the installed module dwarven-tunnel-portal, FEAT.67/FEAT.96); no fake room added. This batch's captures did not include room 86, so the gate and rock were not looked at after the change. Visual acceptance: pending.

Outcome 2026-11-07 round 2 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains, after the verifier): the grey slab was the hold model; it is taken out (see 330: Portal look none) and the opening prop stands at 86's west side, so the entrance can be seen; the banded sandstone south flank is the face-family track (FEAT.196 P6, see 330), not hand data. LH.40-44 still need the bake. Undo: as 330 and drop LH.40-44. Visual acceptance: pending.

## Outcome 2026-11-12 (branch fix/blue-mountains; the user's report from End of the Worn Trail 87, screenshot 7)

Causes. (a) The gate stood apart: the halls' front Portal said look none (a hand line), so the edge bake made the way at 86 W an open way with no mouth and nothing raised behind it; the hand's summits LH.4/8 are never stamped on a room's cell, so the mountain ended a cell short of the gate, and the gate was a hand prop (dwarven rock-face doorway) standing on the grass before it. (b) The blue was four hand rock spots (RH.3, RH.10-12) in 4a5d7a, chosen bluer than the area's own 5a6068. (c) The spots tint only circles; the rest of the mass took the Lhun Valley's limestone from the foothill rooms at its foot (the Blue Mountains area's rooms are all in the instance, none in the world), and the faces between those rooms and the summits were drawn as the hills' brown clay (face_kinds: a hill room beside open land).
Fix (rules). A named range's rock covers its mass: rock_hand.json `ranges` (the Blue Mountains: LH.4, 8-11, 40-44), RegionRock paints the area's land whole over every summit cell and eases it out; the spots are deleted and tests/test_rock_ranges.py forbids a spot on a range. A face against a hand summit is the mountains' rock (bake/face_kinds.py SUMMIT). A way the hand's site seats in raised land is the inset in the face the bake raises (DoorLook.piece_of(); the front way drawn as the inset, CaveMouth.front_shown()); the halls' site in instances_hand.json seats 86 W in a rock_face; the look-none line and the 86 prop are removed (layout_hand.json and their specs).
Needs: the next bake (edges, mouth land, faces); the rock tone is read at load. Visual acceptance: pending the check round (87 and 86).
Undo: revert the branch's data lines (rock_hand ranges -> RH.3/10-12, instances_hand row, layout_hand portals line and 86 prop).

## Closed 2026-11-17: merged into MAPEDIT.330

The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal to close the outdated ones, "Yes, do both".
The request words are copied verbatim into MAPEDIT.330 (section "Merged in 2026-11-17: MAPEDIT.162 ..."); this record is kept as evidence, status superseded by MAPEDIT.330.
