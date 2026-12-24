---
id: "MAPEDIT.679"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "6afc40ed72da9911504e91a765376aa2"
requested_at: "2026-11-13T21:11:44Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "924a2ef7-288c-4b2a-aabd-e1d52d820fe5", "Mapedits"]
stage: "in-progress"
branch: "mapedit/after-housekit-1224"
worktree: "mume3d-take-ticket"
stage_note: "Joined 2026-12-24 with the other three into mapedit/after-housekit-1224; redone on main after House kit lands; session archived, report in storage/mapedit-batch/1223/reports"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-take-ticket", "branch": "mapedit/after-housekit-1224", "started": "2026-12-24T09:50:37Z"}
---

# MAPEDIT.679 — exit north is not blocked. brown fox cannot be missing, its a MOB

## Request and captured context

```json
{
  "context": {
    "current_room": "104164",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104164"
  },
  "created_at": "2026-11-13T21:11:44Z",
  "description": "exit north is not blocked. brown fox cannot be missing, its a MOB",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6afc40ed72da9911504e91a765376aa2",
  "rooms": [
    {
      "authored": {
        "centre": [
          225.0,
          -79.0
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
          225.0,
          -79.0,
          1.37780225276947
        ]
      },
      "key": "mume:10202008",
      "map_id": "104164",
      "mmapper_cell": [
        225,
        -79,
        0
      ],
      "name": "Trail along the Hedge"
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

## Outcome 2026-11-14 (FIX.498, branch fix/498-mobs-not-missing)

Partly fixed. The brown fox is a mob and no longer on the card's Missing line (FIX.498: 778 mob rows map-wide, 0 remain).
Left open: "exit north is not blocked". The heights give 104164's north side S (open, no cliff letter); the words put the
Great Hedge to the north, so what blocks the look is likely the hedge drawn across the way (side looks, FIX.496's area), not
this class.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open: block B4 (open-land sides with no exit that look walkable), for the Caves session. Correction of the note above: Trail along the Hedge 104164 has ways south, east and west only (map 2026-11-25); the user's "exit north is not blocked" reads as: north has no exit yet looks walkable, the Great Hedge the words name should close it. The fox half is done (FIX.498).

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.773 covers it; this place is in its note of 2026-12-21.
