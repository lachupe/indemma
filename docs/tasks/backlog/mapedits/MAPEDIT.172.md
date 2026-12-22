---
id: "MAPEDIT.172"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.172"
owner: "unassigned"
request_id: "47d39fd056879223a988e5032bfb2d95"
requested_at: "2026-10-28T23:26:13Z"
closed: "2026-11-02"
---

# MAPEDIT.172 — this room too

## Request and captured context

```json
{
  "context": {
    "current_room": "7833",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7833"
  },
  "created_at": "2026-10-28T23:26:13Z",
  "description": "this room too",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "47d39fd056879223a988e5032bfb2d95",
  "rooms": [
    {
      "authored": {
        "centre": [
          424.0,
          -59.0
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
          424.0,
          -59.0,
          21.7663040161133
        ]
      },
      "key": "mume:15987196",
      "map_id": "7833",
      "mmapper_cell": [
        423,
        -69,
        0
      ],
      "name": "Back of the Burned Forest"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-29): height statement HS.58 (kind at, was kind level: the release bake held the level form false) in data/overlays/heights_hand.json puts room 7833 (Back of the Burned Forest) level with its west neighbour 7834 (88.5 in the bake against 7833's 100.1). WAITS FOR THE NEXT RELEASE BAKE. Undo: drop HS.58. Look at: (424,-59) beside 7837 (MAPEDIT.171); both should now stand with the rest of the forest. Visual acceptance: pending the bake. Batch: branch mapedit/batch-159-173 (map-edit batch of 2026-10-29: MAPEDIT.159, 161, 171, 172, 173; 164 skipped).

Fix (2026-10-29, branch fix/hs57-hs58-level): the `level` form was never met. The bake's knowledge layer has the place reading area burned-forest-4862538 as a `local_space`, so its nine rooms (7833-7841) leave the land's story (bake/knowledge.py layer["absent"]) and a level statement is held false, why "not on the land of the world frame", and verify failed (level within 24.44). Their floors come from the land cells under the block (MAPEDIT.137 laid it on slope cells). The form these rooms take is `at` (hand_floors()): HS.58 is now kind at, height 82.5625 (= 7834's floor in the bake), so the floor is stated, not relative. Trial of main with it: verify passes, 7833 81 rooms moved against main with the old statements, the Burned Forest block and its neighbours (7837 111.06 to 82.0, 7833 107.0 to 82.56, 7836 99.4 to 92.2, 7835 98.0 to 96.8, 7838 82.0 to 81.0, 7834 82.56 to 82.23, the rest under 0.5), 1330 fine texels of the height field; nothing else. Undo: drop the statement. Visual acceptance still pending.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
