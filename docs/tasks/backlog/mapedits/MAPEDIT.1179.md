---
id: "MAPEDIT.1179"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b944d8ed9561c4fc5022b8725cdf2816"
requested_at: "2026-11-25T22:29:18Z"
closed: "2026-12-11"
---

# MAPEDIT.1179 — there is a strange jump between lower room and this room. This is one place, one instance. The conne

## Request and captured context

```json
{
  "context": {
    "current_room": "5614",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5614"
  },
  "created_at": "2026-11-25T22:29:18Z",
  "description": "there is a strange jump between lower room and this room. This is one place, one instance. The connection should be close",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "b944d8ed9561c4fc5022b8725cdf2816",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -65
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -65,
          -1
        ]
      },
      "key": "mume:4836906",
      "map_id": "5614",
      "mmapper_cell": [
        328,
        -66,
        0
      ],
      "name": "Winding Stairwell"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:29:23.263Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-29 laptop batch): the Winding Stairwell 5614 (328,-65,-1) stands under On a Landing 5615, but A Chamber in the Rock 5611 is drawn with the crypt three cells east and four south (331,-69,-2), tied to it by its way south to 5610; the crypt's other shaft (5613 up to 5619) is off by a different amount, so no shift of the crypt meets both, and moving it carries the collapsed passages (100878 to 123172...) along. Needs a decision on which rooms move (shift the east crypt cluster, or the whole crypt and tunnels) before a hand spec.


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Left open: moving the crypt under the stair is a layout of the whole crypt (note above). (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: May the Underground Crypt with A Chamber in the Rock 5611 move three cells west and four north so that 5611 stands under the Winding Stairwell, leaving the Narrow Winding Stair 5619 a stair two cells off?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> 5611 may move, yes. The whole underground part may be adjusted as needed
