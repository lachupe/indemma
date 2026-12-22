---
id: "MAPEDIT.113"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.113"
owner: "unassigned"
request_id: "e17913e8c1d23ea7fbf0c6cfcaea6d71"
requested_at: "2026-10-25T21:24:06Z"
closed: "2026-11-02"
---

# MAPEDIT.113 — same in this room, but for north and west

## Request and captured context

```json
{
  "context": {
    "current_room": "6982",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6982"
  },
  "created_at": "2026-10-25T21:24:06Z",
  "description": "same in this room, but for north and west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e17913e8c1d23ea7fbf0c6cfcaea6d71",
  "rooms": [
    {
      "authored": {
        "centre": [
          384.0,
          -71.0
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
          -71.0,
          2.31147837638855
        ]
      },
      "key": "mume:4234874",
      "map_id": "6982",
      "mmapper_cell": [
        384,
        -71,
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

Not fixed by the closed-sides fix (FIX.296, 2026-10-26): 6982 north draws nothing, west has boundary kind "none" (MapPresentation's side kind). Left: both sides.

## Status 2026-10-26 late (branch claude/blank-sides-water-edges-15d9d5)

- West: the one-way 6819 Cliff over the Bruinen east -> 6982 opened the side (MapPresentation.water_one_way(), as MAPEDIT.112). The rocks
  (19) were then built but hidden: 6819, with the lower id, owned the shared side with its open copy. MapWindow.update_owners() now shows the
  water's closed copy (water_bank_shown()).
- North: nobody across, a 0.2-0.9 bank over the water. The coordinator chose a bake fix over rock masses (no canal look):
  water_bake.closed_side_banks() raises a wandering bank about a storey high along a water room's closed side (see MAPEDIT.117). In the trial
  the crest stands about 4.3 over the water. NEEDS A RELEASE BAKE.
Captures on arch: /home/db/mume/storage/tmp/blank-sides/{before,after-client} (client) and /home/db/mume/storage/tmp/blank-sides/{trial-main,trial-fix} (bake). Waits for the user's look.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
