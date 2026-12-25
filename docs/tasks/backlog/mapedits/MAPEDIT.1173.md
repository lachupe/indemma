---
id: "MAPEDIT.1173"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5d2812cb859125fb7dd418e7d4cf38bd"
requested_at: "2026-11-25T22:21:44Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "c341416c-2781-4cb5-a0c1-381a2d3af15d", "mapedit-1173"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1173 — exit north may be a normal stair going north up here

## Request and captured context

```json
{
  "context": {
    "current_room": "5587",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5587"
  },
  "created_at": "2026-11-25T22:21:44Z",
  "description": "exit north may be a normal stair going north up here",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "5d2812cb859125fb7dd418e7d4cf38bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          321,
          -70
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          321,
          -70,
          0
        ]
      },
      "key": "mume:1141816",
      "map_id": "5587",
      "mmapper_cell": [
        321,
        -69,
        0
      ],
      "name": "Tower Stairwell"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:21:49.422Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-29 laptop batch): the Tower Stairwell 5587's way north already meets The Tower's Second Floor 5630 (its south side one storey over 5587's north side, MAPEDIT.16; space_dump: no jump). What the way is drawn as (the kind the words give, e.g. a winding stair from "stone stairwell") cannot be set by hand for a north way: the overlay's `ways` takes only up/down and `way_models` only models of the kind already read. Needs a look at the drawn way and likely a rule/code change (a hand way kind for level-crossing compass ways).


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Still open: the way north already meets The Tower's Second Floor 5630 (note above); drawing it as a stair going north and up needs a hand or rule way kind for a compass way that crosses a storey, FEAT.272 S2 (block B10). Left for that track.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.272 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Cause (read in code and the loaded bake data): the way north 5587 to 5630 is a compass exit that climbs one storey; ways are built only for up and down, and the overlay's ways takes no compass side, so nothing draws a climb. Changed: one exact hand line in data/overlays/layout_hand.json (mume:1141816): the model way_rock_cut_steps, 4.6 high, floor [0, 4.2], rising north. Not seen in a picture: the model's look, its fit at the top, what stays of the north doorway under it, and the walking figure (it does not climb the model). FEAT.272 S2 keeps the general rule. claude/mapedit-1173-e0ce43 @ c60e876c56. Views: mapedit1173:5587:side:north, mapedit1173eyes:5587:eyes:0, mapedit1173top:5630:side:south

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 1e743c0b7f, a stone stair rising north. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
