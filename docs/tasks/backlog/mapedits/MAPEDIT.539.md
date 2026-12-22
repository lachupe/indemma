---
id: "MAPEDIT.539"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c9e77bd64cb8a09f01cd8b913a0d7f10"
requested_at: "2026-11-09T22:54:57Z"
closed: "2026-12-12"
---

# MAPEDIT.539 — south lacks proper entrance and instance icon

## Request and captured context

```json
{
  "context": {
    "current_room": "12640",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12640"
  },
  "created_at": "2026-11-09T22:54:57Z",
  "description": "south lacks proper entrance and instance icon",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c9e77bd64cb8a09f01cd8b913a0d7f10",
  "rooms": [
    {
      "authored": {
        "centre": [
          308.0,
          -177.0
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
          308.0,
          -177.0,
          1.01604962348938
        ]
      },
      "key": "mume:10669340",
      "map_id": "12640",
      "mmapper_cell": [
        308,
        -177,
        0
      ],
      "name": "Hollin Road"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B2 2026-11-10, spec `tools/place_by_hand/hand_20261110_b2_ost_in_edhil.json`, branch mapedit/ost-in-edhil-b2; plan storage-notes/followup/B2-layout-plan.md with the coordinator's changes): space:ost-in-edhil's entry says the way south from Hollin Road 12640 into the Breach in the Crumbling Wall 13264 as one of its ways in (`portals`, look "model": display "portal"), so it is drawn with the town's model and icon, not the rules' muted waymark. No cell moves. The entry was a hand line with no spec; the spec now carries it whole (its model and evidence kept as they were).
Undo: drop the `portals` of space:ost-in-edhil from the spec and apply again (or drop `portals` from the space in data/overlays/layout_hand.json).
Visual acceptance: pending (the user's look after the landing).

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> This entrance is not really proper

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): read, not edited. The way south from Hollin Road 12640 ("at the top of sharp cliff ... South-west of here there are the ruins of a big city") leads to the Breach in the Crumbling Wall 13264 ("to smash through this great city wall"), eleven cells west and fourteen south in MMapper; the hand portal draws the town's model there (look model). A proper entrance by the words is a breach in a crumbling city wall at the cliff top, and no such model exists. Left 2026-11-19: needs a model (a breach in a ruined city wall, for docs/model-requests.md through the coordinator) and a picture of today's piece; no hand edit improves it alone. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Well, it's not proper. We need some elven entrance type. render one

Capture rooms: 12640

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261110_b2_ost_in_edhil.json; BUT stage_note: acceptance 2026-11-20: broken, see the r
- the branch field was: mapedit/pack-1119

## Picture check 2026-12-11

Room 12640, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b2/MAPEDIT.539/12640-play-south.png (one orbit view, laptop).

Verdict: retake. Night frame; south gate shape and instance icon not readable. Need a daytime close view looking at the south side.

Missing view: Night frame; south gate shape and instance icon not readable. Need a daytime close view looking at the south side.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Night frame; south gate shape and instance icon not readable. Need a daytime close view looking at the south side.)
