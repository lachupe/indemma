---
id: "MAPEDIT.616"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "e7f9997c940e9f2be56237606fdf0e38"
requested_at: "2026-11-13T19:22:50Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:20Z"}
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
