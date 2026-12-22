---
id: "MAPEDIT.905"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0096fa587a13c77479663e9c75e95a12"
requested_at: "2026-11-17T13:35:14Z"
closed: "2026-12-12"
---

# MAPEDIT.905 — south mixes cave and house. One should be picked. Cave entrance is nice and correct, i think. but it

## Request and captured context

```json
{
  "context": {
    "current_room": "9559",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9559"
  },
  "created_at": "2026-11-17T13:35:14Z",
  "description": "south mixes cave and house. One should be picked. Cave entrance is nice and correct, i think. but it is surrounded by a house",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0096fa587a13c77479663e9c75e95a12",
  "rooms": [
    {
      "authored": {
        "centre": [
          518,
          -66
        ],
        "frame": "space:homestead-road",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:homestead-road",
        "position": [
          518,
          -66,
          0
        ]
      },
      "key": "mume:15320102",
      "map_id": "9559",
      "mmapper_cell": [
        518,
        -66,
        0
      ],
      "name": "Shady Park"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T13:35:25.828Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Left 2026-11-19 (pack-1119): needs code: Faine's Lair (space:faine-s-lair) is already a cave (icon cave); the house round its mouth comes from the rules' flag "opens into a building" (SpaceRules), which no hand field turns off. Reading picked: the cave, as the user prefers.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> still the same. Make it a legendhome

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
