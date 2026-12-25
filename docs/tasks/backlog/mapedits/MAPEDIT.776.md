---
id: "MAPEDIT.776"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ef716c952f0c55f028fff0ef731a9af5"
requested_at: "2026-11-14T23:43:51Z"
landed: "0b5f16233bb8 2026-12-19"
asked_user: "2026-12-24 0b5f16233bb8 669c3c72617c710d the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.776 — why isn't 1n also a house?

## Request and captured context

```json
{
  "context": {
    "current_room": "101329",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101329"
  },
  "created_at": "2026-11-14T23:43:51Z",
  "description": "why isn't 1n also a house?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ef716c952f0c55f028fff0ef731a9af5",
  "rooms": [
    {
      "authored": {
        "centre": [
          389,
          -25.5
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          389,
          -26,
          -2
        ]
      },
      "key": "mume:4367437",
      "map_id": "101329",
      "mmapper_cell": [
        386,
        -19,
        0
      ],
      "name": "Path Bordered by Pine Trees"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:43:56.452Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker note (batch mapedit-1115, 2026-11-15): Not done: the house of a legend home stands in the cell across its front room's side, searched from the front room's MIDDLE cell; Path Bordered by Pine Trees 101329 is two rows deep (MAPEDIT.72), so that cell is its own north row, `face`/`column_reach` finds it taken and Kazadoe's Praying Room 103023 is drawn as a door only. Needs a placement change (search from the room's far edge) or the room one cell deep; not a hand line.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 101329 "Path Bordered by Pine Trees" (Rivendell, ROAD): north exit to 103023 "Kazadoe's Praying Room", a legend home (a player's granted home, one room, an altar and a carpet inside).
- tools/place_by_hand/mapedit8_legend_homes.json space:kazadoe-s-praying-room: display instance, front 101329 north, portal look "door": "drawn only as a door there". It follows the user's rule of 2026-10-18 for the legend-home lane 101336 to 101335.
- Its neighbour north of 101336, Silglin's Laboratory 103028, was given a whole house model by MAPEDIT.875 (tools/place_by_hand/hand_20261116_rivendell.json, Rivendell_House.glb). That is why one is a house and the other a door.
- Reply: not a house because the hand spec says door only; the two legend homes were treated differently by two tickets. See the ask for one rule.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1359 (A legend home on a two-cell room gets only a door, not its house), and this ticket waits for it.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
