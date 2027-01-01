---
id: "MAPEDIT.1843"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "81d05be2158aae32553e1c7cda5c18e9"
requested_at: "2026-12-31T15:36:09Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
landed: "a871c537c2cd 2027-01-01"
review: {"reviewer": "floors reviewer (fresh)", "model": "opus", "day": "2026-12-31", "sha": "875a7cf1d057", "verdict": "land", "check": ["test_fornost_baths.py"], "remaining": "bake, view 3915", "source": "<storage>/topics/town-reports-1231/REVIEW-floors.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "a871c537c2cd 2027-01-01"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d"]
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1843 — also, the pool, is it really under the open air, no roof?

## Request and captured context

```json
{
  "context": {
    "current_room": "3915",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3915"
  },
  "created_at": "2026-12-31T15:36:09Z",
  "description": "also, the pool, is it really under the open air, no roof?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 246244,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 33.7,
      "looking_down_degrees": -46.4,
      "position": [
        3068.71,
        1.55,
        -445.74
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "81d05be2158aae32553e1c7cda5c18e9",
  "rooms": [
    {
      "authored": {
        "centre": [
          218,
          -7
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
          218,
          -7,
          0
        ]
      },
      "key": "mume:10342579",
      "map_id": "3915",
      "mmapper_cell": [
        218,
        -7,
        0
      ],
      "name": "In the Pool"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-31T15:36:15.372Z"
  }
}
```

## What the picture shows

**View:** The camera stands low, about 1.5 units up, and looks north-east (heading 33.7°) and steeply down (46.4°). The viewed room is 3915 "In the Pool", which is also the current room. Its only exit is south.

**What is drawn:**
- **Sky:** Blue sky fills the upper half, with a few white clouds at left and right.
- **Stone walls:** Tan, rough-cut stone blocks cover the centre and left. The wall rises to a curved top edge.
- **Roof edge:** A dark wooden beam or eave runs diagonally from the upper centre to the right, sitting on top of the stone. No roof panels or tiles are visible above it.
- **Left side:** A wooden beam or post runs diagonally across the top left, with a wooden ledge lower left.
- **Windows:** A wooden-framed window with blue-grey shutters sits lower centre, and a second one sits lower right on the same wall.
- **Right side:** A darker grey brick wall fills the right side, with an open gap at the right edge.
- **Overlay:** The bug-report box reads ", the pool, is it really under the open air, no roof?". The minimap and HUD show the room at position 218, -7, 0 on the Fornost-Erain map.

**What looks wrong against the request:**
- The request says the pool is under open air with no roof. The picture shows sky directly above the stone wall top, which fits that, but the wooden eave beam at the roof line is the only structure at the top. It may be a stray piece rather than a roof. Exact description: the beam at centre-upper, running from about (640,430) to (990,600).

**Also seen:**
- The wooden eave beam appears to float; its ends do not clearly meet any support.
- The left wooden post and ledge do not clearly connect to the wall.

**Likely target:** Room 3915 "In the Pool" (high confidence). Whether the ceiling is missing is a moderate-confidence guess, since the roof is not directly in frame at this downward angle.

_Read at intake on 2026-12-31 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1843.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 875a7cf1d057 · floors reviewer (fresh)

- reviewer: floors reviewer (fresh)
- model: opus
- day: 2026-12-31
- sha: 875a7cf1d057
- verdict: land
- check: test_fornost_baths.py
- remaining: bake, view 3915
- source: <storage>/topics/town-reports-1231/REVIEW-floors.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
