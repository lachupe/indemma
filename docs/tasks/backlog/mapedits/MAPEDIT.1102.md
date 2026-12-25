---
id: "MAPEDIT.1102"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "05d4c4f0783d61f72255f369db96eedb"
requested_at: "2026-11-19T23:51:20Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 2b97defd409c021e the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1102 — this rooms belong to be ABOVE the forest, above the exit down. This is like storey or two storey hig

## Request and captured context

```json
{
  "context": {
    "current_room": "11313",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11313"
  },
  "created_at": "2026-11-19T23:51:20Z",
  "description": "this rooms belong to be ABOVE the forest, above the exit down. This is like storey or two storey higher. COuld be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "05d4c4f0783d61f72255f369db96eedb",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -165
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
          216,
          -165,
          1.45126092433929
        ]
      },
      "key": "mume:14937029",
      "map_id": "11313",
      "mmapper_cell": [
        216,
        -165,
        0
      ],
      "name": "Entrance to a Tree Village"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T23:51:29.258Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-12-21

Spec ready 2026-12-21 (batch 1221, branch mapedit/1221-tree-village): tools/place_by_hand/mapedit_20261221_tree_village.json, not applied yet. The 15 rooms up in the trees (11311-11322, 11324-11326) become one instance, space:tree-village, entered up from Large Tree 11304; Village Clothery 11323 keeps its own house inside it. An instance and not a storey of the world: the user allowed it here, and ADR 0203 waits for FEAT.445. This is newer than the user's word of 2026-11-15 on MAPEDIT.390 ("NOT an instance and fits well"), which still holds for the forest floor. Undo: drop the ticket's lines from the spec and the hand layer. Godot checks owed. Visual acceptance: pending.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
