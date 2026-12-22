---
id: "MAPEDIT.171"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.171"
owner: "unassigned"
request_id: "bc9ce2d06ca363ff6a30e74147bdb5ef"
requested_at: "2026-10-28T23:25:46Z"
closed: "2026-11-02"
---

# MAPEDIT.171 — i am pretty sure this room was not supposed to be that high. Can we drop it to the level of the rest

## Request and captured context

```json
{
  "context": {
    "current_room": "7837",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7837"
  },
  "created_at": "2026-10-28T23:25:46Z",
  "description": "i am pretty sure this room was not supposed to be that high. Can we drop it to the level of the rest of the forest?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bc9ce2d06ca363ff6a30e74147bdb5ef",
  "rooms": [
    {
      "authored": {
        "centre": [
          424.0,
          -60.0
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
          -60.0,
          21.7255439758301
        ]
      },
      "key": "mume:14564987",
      "map_id": "7837",
      "mmapper_cell": [
        423,
        -70,
        0
      ],
      "name": "Centre of the Burned Forest"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-29): height statement HS.57 (kind at, was kind level: the release bake held the level form false) in data/overlays/heights_hand.json puts room 7837 (Centre of the Burned Forest) level with its west neighbour 7838 (87.2 in the bake against 7837's 99.9). WAITS FOR THE NEXT RELEASE BAKE: the bake reads heights_hand.json, nothing shows before it (no bake trial possible in a worktree). Undo: drop HS.57 from heights_hand.json. Look at: the Burned Forest block (world cells 423..425,-61..-59), 7837 at (424,-60) should stand with the forest, not as a hump; 7836 and 7835 east of it stay high (97, 98.4), not asked; if 7837 now looks a pit between 7838 and 7836, say so. Visual acceptance: pending the bake. Batch: branch mapedit/batch-159-173 (map-edit batch of 2026-10-29: MAPEDIT.159, 161, 171, 172, 173; 164 skipped).

Fix (2026-10-29, branch fix/hs57-hs58-level): the `level` form was never met. The bake's knowledge layer has the place reading area burned-forest-4862538 as a `local_space`, so its nine rooms (7833-7841) leave the land's story (bake/knowledge.py layer["absent"]) and a level statement is held false, why "not on the land of the world frame", and verify failed (level within 29.06). Their floors come from the land cells under the block (MAPEDIT.137 laid it on slope cells). The form these rooms take is `at` (hand_floors()): HS.57 is now kind at, height 82.0 (= 7838's floor in the bake), so the floor is stated, not relative. Trial of main with it: verify passes, 7837 81 rooms moved against main with the old statements, the Burned Forest block and its neighbours (7837 111.06 to 82.0, 7833 107.0 to 82.56, 7836 99.4 to 92.2, 7835 98.0 to 96.8, 7838 82.0 to 81.0, 7834 82.56 to 82.23, the rest under 0.5), 1330 fine texels of the height field; nothing else. Undo: drop the statement. Visual acceptance still pending.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
