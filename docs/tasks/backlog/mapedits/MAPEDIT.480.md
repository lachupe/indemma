---
id: "MAPEDIT.480"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8f5ad0e49a316537196d576f2ae7aef2"
requested_at: "2026-11-07T17:17:46Z"
closed: "2026-12-12"
---

# MAPEDIT.480 — draw water to the south and a wall to the west

## Request and captured context

```json
{
  "context": {
    "current_room": "119659",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119659"
  },
  "created_at": "2026-11-07T17:17:46Z",
  "description": "draw water to the south and a wall to the west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8f5ad0e49a316537196d576f2ae7aef2",
  "rooms": [
    {
      "authored": {
        "centre": [
          209.0,
          -193.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          209.0,
          -193.0,
          0.0
        ]
      },
      "key": "mume:13375",
      "map_id": "119659",
      "mmapper_cell": [
        208,
        -193,
        0
      ],
      "name": "On the Docks"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c9dc3e975 (with MAPEDIT.481): On the Docks 119659 has open water on its south side (side kind open_water, no bank) and a stone wall west (and east, 481). No edit. Undo: drop the fields of the 119659 line in tools/place_by_hand/tharbad.json. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 119659 On the Docks: west wall is there, but south beyond the dock is boulders and flat land, no water.

Look at: 119659-side-south

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.480/119659-play-south.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.480/119659-play-west.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.480/119659-side-south.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.480/119659-side-west.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.480/119659-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.480/119659-close.png

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the wall west holds (the verifier saw it). The water south does not: the hand side kind open_water on 119659 south is written (tharbad.json) but the bake draws land and boulders.
Left 2026-11-19: needs code: FIX.564 (The Greyflood 11597, the docks' way south, lies a storey lower in the row north under the city, so no water room is beyond the side). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> We need 2-3 rooms of water at the actual docks, or squeeze the docks more north

Capture rooms: 119659

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: tharbad.json; BUT stage_note: acceptance 2026-11-20: broken, see the record
- the branch field was: mapedit/pack-1119

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
