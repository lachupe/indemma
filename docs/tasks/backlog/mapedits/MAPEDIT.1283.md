---
id: "MAPEDIT.1283"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8ddf78e2c3899d0209ff8d9de94b9be6"
requested_at: "2026-11-28T00:59:12Z"
stage: "shots"
branch: "mapedit/rework-1130@43b159d8d"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1283 — squeeze this room into 14677, take northern part, make sure the door is properly between the rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "14679",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14679"
  },
  "created_at": "2026-11-28T00:59:12Z",
  "description": "squeeze this room into 14677, take northern part, make sure the door is properly between the rooms",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "8ddf78e2c3899d0209ff8d9de94b9be6",
  "rooms": [
    {
      "authored": {
        "centre": [
          347,
          -173
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          347,
          -173,
          10.8084239959717
        ]
      },
      "key": "mume:6958854",
      "map_id": "14679",
      "mmapper_cell": [
        347,
        -173,
        0
      ],
      "name": "Down a Steep Slope"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:59:19.869Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/mapedit_1129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. Down a Steep Slope 14679 is the north half of A Small Knoll 14677's cell (347,-170); 14677 keeps the south half; the door is their shared side; 14679 north meets 14678. Height 45.5 (HS.782), between the knoll (50) and the crevice floor (41). Undo: drop the 14677/14679 lines and HS.782. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/mapedit_1129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.

## Verification 2026-11-30: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Down a Steep Slope 14679 is inside the same roofed block; the slope down into the crevice does not show.

Look at: Orbit over 14679.

Pictures:
- <storage>/tmp/shots-s1129q/cmp/me-14679.png

Handoff (2026-11-30 rework, laptop): mapedit/rework-1130@43b159d8d. Cause: the landed `at` floors HS.781 (14678 at 41.0) and HS.782 (14679 at 45.5) held while the landing bake laid the ledge 14676 at 46.0 and the knoll 14677 at 38.5 (data/world/heights.json): the floor stood only 5 under the ledge and the slope 7 over the knoll, so ledge and slope made one flat-topped block (the "roof") with a shallow pit in one quarter. Fix: relative statements that follow the land: HS.781 ledge 14676 >= floor 14678 + 14, HS.782 knoll 14677 >= slope 14679 + 2, HS.820 slope >= floor + 2, HS.821 ledge >= slope + 8 (data/overlays/heights_hand.json); the spec mapedit-1129-misty-west is unchanged (check --drift: no drift). Needs the landing bake; look: me-14678:14678:orbit:200:1.0:45 (the floor and the slope far under the ledge, open from above). Undo: put the `at` statements back from git history and drop HS.820/821.
