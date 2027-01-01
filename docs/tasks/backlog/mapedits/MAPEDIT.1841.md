---
id: "MAPEDIT.1841"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b978d07a12c8510e8d8ccf674289f0d1"
requested_at: "2026-12-31T15:27:50Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
review: {"reviewer": "cove reviewer (fresh)", "model": "opus", "day": "2026-12-31", "sha": "bde11ecdcfdb", "verdict": "land", "check": ["test_frame_land.py", "crowd_smoke"], "remaining": "bake; then look at 1714 (sign post, boat seller, arrivals, dropped items), 60181 north, 5406", "source": "<storage>/topics/town-reports-1231/REVIEW-cove.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
user_word: {"quote": "Screenshots look great. Close the tickets", "day": "2027-01-02", "source": "the user in the map edit session", "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2027-01-02"
---

# MAPEDIT.1841 — this rooms here are too square

## Request and captured context

```json
{
  "context": {
    "current_room": "1714",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1714"
  },
  "created_at": "2026-12-31T15:27:50Z",
  "description": "this rooms here are too square",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 158688,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 348.9,
      "looking_down_degrees": 34.4,
      "position": [
        80.19,
        58.33,
        783.73
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "b978d07a12c8510e8d8ccf674289f0d1",
  "rooms": [
    {
      "authored": {
        "centre": [
          30,
          -79
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          30,
          -79,
          0
        ]
      },
      "key": "mume:10309700",
      "map_id": "1714",
      "mmapper_cell": [
        30,
        -79,
        0
      ],
      "name": "Small Cove"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-31T15:27:56.694Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading about 349°, so slightly west of north) and tilts down about 34° from a raised height. The player is in Small Cove (map id 1714), which is also the viewed room.

**What is drawn:**
- **Centre-bottom, the viewed room:** a square, flat, sandy-tan tile sitting in dark teal water. Its edges are perfectly straight and square.
- **Around the tile:** on the east side, a bank of green shrubs and rocks curves around the water. The sea is further east, with brown ground between.
- **North:** a white wall with pillars and a sandy yard behind it, then a pale grey stone road running east-west.
- **West/left:** long white buildings with grey slate roofs and dark trim, plus a few grey-roofed structures near the top left.
- **Bottom-left:** pale paving slabs along a strip of shore, and brown tilled ground.
- **Overlay:** the bug-report text box covers the lower centre of the view.
- **Figure:** a small dark figure stands on the sand near the centre of the tile.

**What looks wrong against the request:**
- The request says the rooms are "too square". The viewed room, Small Cove (1714), is a hard-edged square tile in the water, with no irregular shoreline. It should probably be a more natural, uneven shape that blends into the bank. The room has exits north, east and west, so the sides facing those exits should open rather than end in square edges.

**Also seen:**
- The room's south side ends abruptly in water with no bank or transition.
- The pale paving slabs at bottom-left look like a separate grey strip, not connected to the tile.

**Likely target:** Small Cove, map id 1714. I am fairly confident (about 80%) because it is the viewed and current room. The square footprint is the piece the request most likely means.

_Read at intake on 2026-12-31 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1841.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · bde11ecdcfdb · cove reviewer (fresh)

- reviewer: cove reviewer (fresh)
- model: opus
- day: 2026-12-31
- sha: bde11ecdcfdb
- verdict: land
- check: test_frame_land.py, crowd_smoke
- remaining: bake; then look at 1714 (sign post, boat seller, arrivals, dropped items), 60181 north, 5406
- source: <storage>/topics/town-reports-1231/REVIEW-cove.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Owed before landing

On the joint branch with cc845ef7f7 (a compile fault in drawn_ground.gd is cured there): crowd_smoke (wet_beach), room_steps_smoke, frame_land_made_up_smoke, instance_floors_smoke.

## Closed by the user, 2027-01-02

> Screenshots look great. Close the tickets

Source: the user in the map edit session. Recorded by 2e348d3e-1bd7-53f9-a43e-a98404ee970d.
