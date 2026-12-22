---
id: "MAPEDIT.490"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3bc0d0081a9a0503e184def1af7fc7cd"
requested_at: "2026-11-07T17:25:16Z"
closed: "2026-12-16"
---

# MAPEDIT.490 — this room and all consequent rooms south may be placed where they belog - next to the nothern room

## Request and captured context

```json
{
  "context": {
    "current_room": "11675",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11675"
  },
  "created_at": "2026-11-07T17:25:16Z",
  "description": "this room and all consequent rooms south may be placed where they belog - next to the nothern room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3bc0d0081a9a0503e184def1af7fc7cd",
  "rooms": [
    {
      "authored": {
        "centre": [
          229.0,
          -187.0
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          229.0,
          -187.0,
          1.0
        ]
      },
      "key": "mume:16306969",
      "map_id": "11675",
      "mmapper_cell": [
        224,
        -187,
        0
      ],
      "name": "An Ascending Passage"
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

Left 2026-11-19 (pack-1119): not done by hand. The Hidden Pit 11676 and the Tube rooms stand at MMapper's x and two cells south, the Ascending Passages (11675, 11674), the Slimy Platform, the Rank Landing and the pools and Murky Tunnels round them (13 rooms on storey 1) five cells east: the solver's fallback for the sewers (space:the-dungeons-of-tharbad: 36 rooms, "A Dark and Smelly Pool (11670) would stand in the cell of A Large Warehouse (11664)"). Moving 11675 and the rooms south next to 11676 means moving all 13, which breaks the stacked ways 11686 down to 11687 and 11670 down to 11669 (two new jumps for one fixed). Needs a relayout of the sewers' storeys 0 to 2 together (a bigger hand spec or the solver), not one hand line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> This is not done. Room 11675 is misplace somewhere east. It should be right south and all following rooms shoud also be moved where they below. THe block

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed as stale. Nothing matching found on main (walls, surfaces and layout were rewritten since the request); a fresh report with a picture opens a fresh ticket.
