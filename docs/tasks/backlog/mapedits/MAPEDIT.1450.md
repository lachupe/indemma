---
id: "MAPEDIT.1450"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "291a77d55be8962c48811bbe152089d9"
requested_at: "2026-12-15T21:53:48Z"
verification: {"visual": "Full-size west and entrance rooms with connected rear pair"}
topic_plan: "docs/plan/prancing-pony-art.md"
fast_check: "Check game room, lounge and entrance widths and alignment"
deep_check: "Walk all branches after baking and compare street and cutaway"
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "4a73611598d4 2026-12-16"
stage: "shots"
branch: "fix/1172-pony-in-bree"
stage_note: "Verifier \u00b7 visual \u00b7 Full-size west and entrance rooms with connected rear pair \u00b7 capture --queue"
---

# MAPEDIT.1450 — Bree, restore the Game Room and the inn entrance to full size

## Request and captured context

```json
{
  "context": {
    "current_room": "117612",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117612"
  },
  "created_at": "2026-12-15T21:53:48Z",
  "description": "I just realized 1 west is actually free. This room may be placed there in normal size. The room 2e is also free, so the entrance may be placed normal. The only two rooms, which as smaller are the room E E N and E or it",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 93230,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 3.1,
      "looking_down_degrees": 50.4,
      "position": [
        3466.5,
        43.5,
        1219.52
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "291a77d55be8962c48811bbe152089d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          241.800003051758,
          -109
        ],
        "frame": "space:the-prancing-pony",
        "size": [
          0.600000023841858,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          243,
          -109,
          0
        ]
      },
      "key": "mume:15949170",
      "map_id": "117612",
      "mmapper_cell": [
        242,
        -109,
        0
      ],
      "name": "Game Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-15T21:53:55.580Z"
  }
}
```

## What the picture shows

The cutaway shows the narrow west rooms, spare ground west of them and a change of floor finish inside the footprint.

## Acceptance

- Put Game Room 117612 one cell west of Lounge 117610 and the entrance 117079 one cell east of it. All three use ordinary Bree cells.
- Check the rear pair at full size first. The original request allowed smaller rear rooms. Record any measured obstruction before shrinking either.

## Processing and acceptance

Covered by FIX.1172. The user's December 15 correction removes the miniature. Check the five-room layout together before changing the town kit.

Capture rooms: 117612 117610 117079 117080 117611

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1450.webp

## Retake 2026-12-19

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the five rooms (117612 TL, 117610 ML with the west double door to the street, 117611 MR, 117079 BL, 117080 BR in the overviews) are all drawn at the same full cell size and joined by openings, but no picture names which cell is '1 west' (the Game Room), which is the entrance '2e', or which are 'E E N' and 'E', so clauses 1-5 cannot each be answered with a place; the before-picture is not readable here
Missing view: overview of the inn block with room ids/names labelled, plus eye height from 117610 toward east and from the street toward the entrance door
Capture plan: 5fef60bf38c7e1cfdbd67d3a57edf4dd97c3b4a84bf2ea09adb9c89dbf1e1f79
