---
id: "MAPEDIT.1513"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "04b19d211121e2dd1240ae2ddbe20445"
requested_at: "2026-12-19T23:53:16Z"
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Trace fence and arrow ownership independently at both sides."
verification: {"visual": "Show both sides of bridge 11530 without grey fences, with both east and west arrows visible. Exercise both ways to 11595 and back."}
deep_check: "Capture with navigation markers enabled. Verify east and west separately even though the destination is shared. Walk north and south without obstruction."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House kit"]
user_word: {"quote": "The 5 don't need a review, this was the review, close them", "day": "2026-12-21", "source": "Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778", "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# MAPEDIT.1513 — Also, remove this grey fences west and east of the bridge. Keep the arrows

## Request and captured context

```json
{
  "context": {
    "current_room": "11530",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11530"
  },
  "created_at": "2026-12-19T23:53:16Z",
  "description": "Also, remove this grey fences west and east of the bridge. Keep the arrows",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 208642,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1,
      "looking_down_degrees": 49,
      "position": [
        2991.38,
        41.64,
        2544.64
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "04b19d211121e2dd1240ae2ddbe20445",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -192,
          0
        ]
      },
      "key": "mume:1529262",
      "map_id": "11530",
      "mmapper_cell": [
        213,
        -192,
        0
      ],
      "name": "On the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:53:22.382Z"
  }
}
```

## What the picture shows

**View**
The camera looks north (heading 1°) from above and in front, tilted down about 49°, at a height of about 42 units. The viewed room is "On the Bridge" (map id 11530), and the player stands on the bridge, near the north end.

**What is drawn**
- **Centre:** a narrow stone-paved bridge runs north to south across the middle of the picture. Its edges have low, pale grey-white kerbs. A small figure (the player) stands on it near the north end. A label "crack" sits at the north end.
- **West and east of the bridge:** teal water fills both sides, on the same level as the bridge's surroundings and lower than the north bank.
- **Arrows:** two flat dark-grey plates with cyan arrows float on the water, one west of the bridge (left, "←→") and one east (right, "→←"). Each has the label "Under the Bridge, 1 storey down".
- **North bank:** tan-beige rubble and boulders along the water's edge, with a flat stone walkway behind. A short stone stair stands at the far left (west) in the water.
- **South:** a pale stone wall runs along the bottom right, and a brown-roofed building fills the bottom left.
- **Buildings:** dark slate-roofed houses to the north and north-east, and a brown-roofed building on the east edge.

**What looks wrong against the request**
- The request asks to remove the grey fences west and east of the bridge. The only grey, fence-like items next to the bridge are the pale kerbs along its own sides (about x 790 and x 875 on screen). These are the bridge's parapets, not fences on the water. This is a guess: no fence stands in the water itself.
- The two arrows (west and east of the bridge, on the water) must be kept, as requested.

**Also seen:**
- A pale stone wall at bottom right (south-east) and a short wall at bottom left, both grey-white, could be mistaken for fences.
- Rubble on the north bank looks like broken terrain.

**Likely target**
- The room "On the Bridge" (map id 11530) is the only captured room, and the request most likely refers to it. I am fairly sure of this, since the viewed room and current room are both 11530.
- The piece the request most likely points at is the bridge's side kerbs. I am not confident about this (roughly 50%), because no separate fence is visible.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- East and west grey fences are gone and both arrows remain visible and usable.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1513.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 67c31d6a34 removes the side platforms. Verify both arrows still work on the bridge. Keep individual visual acceptance pending.

## Note 2026-12-21

Offline independent drops from 11530 east and west each reached 11595. Both FarWay labels visible in tree simultaneously, no Passage stairs on either. Walked 11523 to 11531 via deck and back. 22 checks passed. The water has no direct exit back up, so each drop starts on deck. Screenshots of actual arrows and fence absence still pending. See storage/topics/feat-633/review-43/bridge.txt and bridge.gd.

## Note 2026-12-21

User believes this was already fixed in earlier screenshots. Rechecked evidence under storage/. kit-deck-shots/top.png and crossing.png show both arrows and no grey fence across the openings. bridge.txt independently checks both drops into 11595. Keep stone parapet. Treat as verification only unless concrete contrary evidence emerges. Pending independent review.

## Note 2026-12-21

Accepted by the user, 2026-12-21 16:21 CET, in the Codex House Kit chat: "The 5 don't need a review, this was the review, close them" (1484, 1485, 1487, 1489, 1513). No further review or user look is due; this replaces "Pending independent review" above. The status stays open only because tools/accept.py apply refuses a done status without a review record (task_index.py set_status, ADR 0371).

## Closed by the user, 2026-12-21

> The 5 don't need a review, this was the review, close them

Source: Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778. Recorded by de1f7735-7aa1-43a8-b8e6-bbcdf0609d17.
