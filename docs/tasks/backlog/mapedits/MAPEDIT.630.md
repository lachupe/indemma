---
id: "MAPEDIT.630"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f18ef0c3540c99ac9d3a278597262491"
requested_at: "2026-11-13T19:55:29Z"
closed: "2026-11-30"
---

# MAPEDIT.630 — south is a solid wall, no exit

## Request and captured context

```json
{
  "context": {
    "current_room": "117303",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117303"
  },
  "created_at": "2026-11-13T19:55:29Z",
  "description": "south is a solid wall, no exit",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f18ef0c3540c99ac9d3a278597262491",
  "rooms": [
    {
      "authored": {
        "centre": [
          217.0,
          -52.0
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
          217.0,
          -52.0,
          1.17994225025177
        ]
      },
      "key": "mume:10788490",
      "map_id": "117303",
      "mmapper_cell": [
        217,
        -52,
        0
      ],
      "name": "Sombre Brushwood"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-14, FIX.496, branch fix/496-open-sides): closed as a sample of the class FIX.496 fixes for every room. 117303 south (117299:north|117303:south), a dry-stone wall with a stretch of low bank mounds had a walkable gap of 2.35 units along it where nothing waist high stood (the census on the release land of 2026-11-14: 4604 sides with no exit drawn walkable before, 0 after). The cause: a ridge's or escarpment's side the land closed over only half its length was left to the land whole, and knee-high scree, mounds and ruin rubble counted as closing (a piece of 0.5); now a side is closed where something 1.0 tall stands or the land is unwalkable, and the bake fills the rest. No hand data, nothing to undo here (the rule is bake/side_checks.py CLOSE_H). WAITS FOR THE NEXT RELEASE BAKE. Visual acceptance: pending the bake.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1809.json):

> Still open

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o630): 117303 south is a split-rail fence with thicket, one short gap near the middle. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Triage 2026-11-30

Verdict b (duplicate or same topic): Same doors/exits class as FIX.512: its Linked line names MAPEDIT.630 (117303) from the 2026-11-14 18:09 acceptance; walls worker look 2026-11-22 saw a split-rail fence with one gap. Superseded by FIX.512. Table: docs/tasks/triage-stale-1130.md.
