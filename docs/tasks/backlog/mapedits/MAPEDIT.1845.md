---
id: "MAPEDIT.1845"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a2d7cd4cdece45075c34386e039765d6"
requested_at: "2026-12-31T15:41:43Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
landed: "697d4e3ffa4f 2027-01-01"
review: {"reviewer": "floors reviewer (fresh)", "model": "opus", "day": "2026-12-31", "sha": "875a7cf1d057", "verdict": "land", "check": ["active_area_smoke"], "remaining": "active_area_smoke must run before landing; views 119803 110561 101332", "source": "<storage>/topics/town-reports-1231/REVIEW-floors.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "697d4e3ffa4f 2027-01-01"}
stage: "live"
stage_note: "Missing to close: the rest of the work: active_area_smoke must run before landing; views 119803 110561 101332; the builder's name, to know the review is independent (ticket_review.py attribute MAPEDIT.1845 --session=NAME); the picture check (the request stores a camera)"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d"]
---

# MAPEDIT.1845 — this thing shouldnt starn in the way, really

## Request and captured context

```json
{
  "context": {
    "current_room": "119803",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119803"
  },
  "created_at": "2026-12-31T15:41:43Z",
  "description": "this thing shouldnt starn in the way, really",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 191156,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 181,
      "looking_down_degrees": 6.4,
      "position": [
        3115.2,
        1.55,
        -431
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a2d7cd4cdece45075c34386e039765d6",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -8
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -8,
          0
        ]
      },
      "key": "mume:7690034",
      "map_id": "119803",
      "mmapper_cell": [
        221,
        -8,
        0
      ],
      "name": "Market Square"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-31T15:41:49.138Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at ground level (height about 1.5) and looks roughly south (heading 181°), tilted down about 6°. The viewed room is Market Square (map id 119803), which the client marks as the current room. Its exits are north, east, south and west.

**2. What is drawn:**
- **Ground:** Large tan-beige paving stones throughout, with a darker cobbled patch in the lower left.
- **Centre-back:** A massive dark wooden archway or gate frame set into grey stone brick walls. Through it is an opening showing a lit forge or hearth with a fire, a low wooden bench, and more grey walls beyond.
- **Left:** Grey stone walls, a red banner with a yellow emblem hanging from a black iron bracket, a black lantern on a wall, and a small dark wooden structure (a stall or well-like box) on the ground.
- **Right:** Grey stone wall, a lower stone step, and a further open stone area.
- **Foreground, centre-right:** A dark wooden cart with a black box body and large black wheels, labelled "Cart" in a dark tag. It sits on the paving, in front of the archway opening, and is the nearest large object to the camera.

**3. What looks wrong against the request:** The request says the thing should not stand in the way. The Cart is standing on the open paving directly in front of the archway and the path through to the forge, and it blocks the view and walkway. It should instead be off to one side or out of the passage, or not blocking the way at all. Whether it should be removed or just moved is not stated, so I treat moving it aside as the likeliest reading.

**Also seen:** The dark wooden structure at left and the lantern look slightly oversized against the wall. The cart's wheels seem to sink into the paving; this is hard to judge from the angle.

**4. Likely target:** The Cart object in Market Square (119803). Confidence is high (about 85%) for the Cart. The exact placement relative to the room's exits is a guess, since the room's compass sides are not clear from the image alone.

_Read at intake on 2026-12-31 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1845.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 875a7cf1d057 · floors reviewer (fresh)

- reviewer: floors reviewer (fresh)
- model: opus
- day: 2026-12-31
- sha: 875a7cf1d057
- verdict: land
- check: active_area_smoke
- remaining: active_area_smoke must run before landing; views 119803 110561 101332
- source: <storage>/topics/town-reports-1231/REVIEW-floors.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
