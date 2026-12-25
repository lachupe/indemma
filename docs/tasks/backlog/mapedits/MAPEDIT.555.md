---
id: "MAPEDIT.555"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bc5004aa5b7897d6ba5968cd50e57f47"
requested_at: "2026-11-09T23:11:57Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 1f339a595ec1949b the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.555 — this roum look much better as an instance with the rock lid etc. There is exactly place for it. Or a

## Request and captured context

```json
{
  "context": {
    "current_room": "14934",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14934"
  },
  "created_at": "2026-11-09T23:11:57Z",
  "description": "this roum look much better as an instance with the rock lid etc. There is exactly place for it. Or at least there needs to be a rock mass to the north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bc5004aa5b7897d6ba5968cd50e57f47",
  "rooms": [
    {
      "authored": {
        "centre": [
          354.0,
          -154.0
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
          354.0,
          -154.0,
          4.77241849899292
        ]
      },
      "key": "mume:11521604",
      "map_id": "14934",
      "mmapper_cell": [
        354,
        -154,
        0
      ],
      "name": "Gully"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B4 2026-11-10, branch mapedit/rocks-b4): not done; held back by the world-cell rule. The Gully 14934 is a world room (354,-154, storey 0). Making it an instance (with a rock lid) would leave its cell empty. That is the same failure that pulled MAPEDIT.528 and 530 from pkg-1110b (a closed hollow, a side with no pieces). It waits for P2.2's fix that gives ground to the cells an instance vacates.
The alternative, "a rock mass to the north" (over the Valley Cave 14935 at 354,-153, the Gully's way north), is land or bake work, not props. It goes to P2.2 as well.
Undo: nothing written.
Waits: open until P2.2's vacated-cells fix lands, or the rock mass is made in the land.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: keep open as is; no direction beyond the request itself yet.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
