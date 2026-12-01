---
id: "MAPEDIT.1282"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e5465c47f2cdeca0fb035f28cbd92df2"
requested_at: "2026-11-28T00:58:26Z"
stage: "shots"
branch: "mapedit/rework-1130@43b159d8d"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1282 — ok, this and southern rooms need to be squeezed into rooms 14676 space and be dropped in height. Thi

## Request and captured context

```json
{
  "context": {
    "current_room": "14678",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14678"
  },
  "created_at": "2026-11-28T00:58:26Z",
  "description": "ok, this and southern rooms need to be squeezed into rooms 14676 space and be dropped in height. This and southen rooms are crevicve",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "e5465c47f2cdeca0fb035f28cbd92df2",
  "rooms": [
    {
      "authored": {
        "centre": [
          347,
          -172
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
          -172,
          10.6827449798584
        ]
      },
      "key": "mume:2780190",
      "map_id": "14678",
      "mmapper_cell": [
        347,
        -172,
        0
      ],
      "name": "At the Bottom of the Crevice"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:58:34.729Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/mapedit_1129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. At the Bottom of the Crevice 14678 is the east half of 14676's cell at 41.0 (HS.781); Down a Steep Slope 14679 went into 14677's cell instead (MAPEDIT.1283, the later word), dropped to 45.5 (HS.782). Their old cells (347,-172), (347,-173) are free. Undo: drop the 14678/14679 lines and HS.781/782. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/mapedit_1129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.

## Verification 2026-11-30: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same block as 1281: At the Bottom of the Crevice 14678 sits under a flat rock roof; no drop into the crevice is seen.

Look at: Orbit over 14678.

Pictures:
- <storage>/tmp/shots-s1129q/cmp/me-14678.png

Handoff (2026-11-30 rework, laptop): mapedit/rework-1130@43b159d8d. Cause: the landed `at` floors HS.781 (14678 at 41.0) and HS.782 (14679 at 45.5) held while the landing bake laid the ledge 14676 at 46.0 and the knoll 14677 at 38.5 (data/world/heights.json): the floor stood only 5 under the ledge and the slope 7 over the knoll, so ledge and slope made one flat-topped block (the "roof") with a shallow pit in one quarter. Fix: relative statements that follow the land: HS.781 ledge 14676 >= floor 14678 + 14, HS.782 knoll 14677 >= slope 14679 + 2, HS.820 slope >= floor + 2, HS.821 ledge >= slope + 8 (data/overlays/heights_hand.json); the spec mapedit-1129-misty-west is unchanged (check --drift: no drift). Needs the landing bake; look: me-14678:14678:orbit:200:1.0:45 (the floor and the slope far under the ledge, open from above). Undo: put the `at` statements back from git history and drop HS.820/821.
