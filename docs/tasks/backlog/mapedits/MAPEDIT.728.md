---
id: "MAPEDIT.728"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e055d4646007873d381736d86211b8ea"
requested_at: "2026-11-14T16:03:15Z"
implementers: ["c0c31201-2451-4d52-9b47-d9b1917d38ce", "mapedit-728"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.728 — the openings somehow stopped working properly. There is an archway - a great one! But there is no wa

## Request and captured context

```json
{
  "context": {
    "current_room": "5048",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5048"
  },
  "created_at": "2026-11-14T16:03:15Z",
  "description": "the openings somehow stopped working properly. There is an archway - a great one! But there is no wall, the archway should have walls next to it.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e055d4646007873d381736d86211b8ea",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -81
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          265,
          -81,
          0
        ]
      },
      "key": "mume:481690",
      "map_id": "5048",
      "mmapper_cell": [
        265,
        -81,
        0
      ],
      "name": "Old Castle Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:03:20.316Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker me-1201d, 2026-12-01: block B5 (an archway exit with no wall either side, like MAPEDIT.1242); the side closers census on main's bake now lays closing pieces on 5048's west and east (55 and 99, kit none), but whether they read as walls beside the gate needs the B5 picture; left for the Caves session.

## Map-edit package 2026-12-21

One part belongs to FIX.793; see its note of 2026-12-21.

## Session 2026-12-23

Cause: the gate side 5047 north is left bare by side_city.interface_keys() although hand line mapedit728-old-castle-ruin-walls names it (0 pieces in the baked data). Already fixed by 9a78ed4b4c (FIX.1548), on origin/test/next-bake-1223, not on main; no second change made. Trial of that one edge with the commit lays ruined walls both sides of the archway window; no picture. Views after a bake with it: 5048 side south, 5047 side north. Open: ruin walls about 2.1-2.4 high, may read low beside the gate.

## Status 2026-12-23

Looked into today; it waits on FIX.1548 (a hand-lined side near a town).

## Outcome 2026-12-24: met

The bare gate side was FIX.1548. On main since b0bf5cc589 or later (checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
