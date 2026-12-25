---
id: "MAPEDIT.616"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e7f9997c940e9f2be56237606fdf0e38"
requested_at: "2026-11-13T19:22:50Z"
implementers: ["2daaccdb-286e-4226-b5c9-2e67ec1c36b9", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-616"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.616 — this room should be styled as a balcony

## Request and captured context

```json
{
  "context": {
    "current_room": "4026",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4026"
  },
  "created_at": "2026-11-13T19:22:50Z",
  "description": "this room should be styled as a balcony",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e7f9997c940e9f2be56237606fdf0e38",
  "rooms": [
    {
      "authored": {
        "centre": [
          208.0,
          -13.0
        ],
        "frame": "space:the-old-castle",
        "size": [
          1.0,
          1.0
        ],
        "storey": 4
      },
      "display": {
        "frame": "space:the-old-castle",
        "position": [
          208.0,
          -13.0,
          4.0
        ]
      },
      "key": "mume:13922832",
      "map_id": "4026",
      "mmapper_cell": [
        200,
        -12,
        0
      ],
      "name": "On the Balcony"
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

## Triage 2026-11-14 (arch)

Put back (code and model). The room is INDOORS in MMapper and the client has no balcony look (a platform jutting from the tower wall with a parapet, open sky, the view south); added as a row to docs/model-requests.md (module:tower-balcony-stone-mannish), and its placement needs code (a balcony room kind on the side away from its way north).

Worker me-1201d, 2026-12-01: On the Balcony 4026 is the Old Castle of Fornost: the Cities track's (its citadel tower with the balcony is `building:fornost-citadel-tower`, placed 2026-11-28 for the outside icon); skipped here.

## Map-edit package 2026-12-21

One part belongs to FEAT.322; see its note of 2026-12-21.

## Session 2026-12-23

The 12-21 hand parapet (east, south, west) is on main; the north side drew nothing (no pieces on 4026:north|4027:south in the baked side_pieces.bin), so no tower wall stood behind the balcony. Added boundaries north stone by hand (kit wall, way open). Needs a bake; not seen. Left: plank floor (reading, from the hall), room still 16 m deep. Branch claude/mapedit-616-b2796c @ 7c2955afb6; views balcony:4026:eyes:0, balcony:4026:eyes:180, balcony-top:4026:orbit:180:0.6:22

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 0265cf482b, the tower wall behind the balcony. Plank floor and depth not changed. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
