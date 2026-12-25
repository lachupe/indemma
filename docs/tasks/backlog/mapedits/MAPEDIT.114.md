---
id: "MAPEDIT.114"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.114"
owner: "unassigned"
request_id: "59ea549ec1eff5dd4b22e3fd8b65e6e9"
requested_at: "2026-10-25T21:24:21Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 a747c05574115d93 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.114 — east seems available

## Request and captured context

```json
{
  "context": {
    "current_room": "6981",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6981"
  },
  "created_at": "2026-10-25T21:24:21Z",
  "description": "east seems available",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "59ea549ec1eff5dd4b22e3fd8b65e6e9",
  "rooms": [
    {
      "authored": {
        "centre": [
          384.0,
          -72.0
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
          384.0,
          -72.0,
          2.12465214729309
        ]
      },
      "key": "mume:11753726",
      "map_id": "6981",
      "mmapper_cell": [
        384,
        -72,
        0
      ],
      "name": "North Bruinen"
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

## Status 2026-10-26 (coordinator, from FIX.296's census)

Fixed by the closed-sides fix (FIX.296, 2026-10-26): 6981 east (a 4.3-4.6 step over a slope under 45 degrees) now stands a rock line. Waits for the user's look.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): reject. Still looks quite available

Triage 2026-11-07 (map-edit coordinator): another track's: sides FIX.296.

## Water sides 2026-11-22 (walls worker)

The user, 2026-11-22, on closed sides across open water: "If i requested the rooms to connect, then leave this connection as is - i asked for several rivers to flow under the bridges, where the room was missing." No class rule: water to water stays open unless a ticket asks for a barrier there.
6981 east: a closed side with reeds, thicket and stones laid (55 pieces, 2026-11-22 bake); not water on both sides, so not this class; the reeds close nothing (FIX.496b). Needs a picture of its own; stays open.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
