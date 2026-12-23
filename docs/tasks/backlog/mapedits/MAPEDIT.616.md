---
id: "MAPEDIT.616"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "e7f9997c940e9f2be56237606fdf0e38"
requested_at: "2026-11-13T19:22:50Z"
implementers: ["2daaccdb-286e-4226-b5c9-2e67ec1c36b9", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-616"]
stage: "in-progress"
branch: "mapedit/me1223-c-sessions"
worktree: "mume3d-me1223-c"
stage_note: "fixed for the next map-edit package; in review"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-c", "branch": "mapedit/me1223-c-sessions", "started": "2026-12-23T20:10:37Z"}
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
