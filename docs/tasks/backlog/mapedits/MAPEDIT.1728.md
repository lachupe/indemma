---
id: "MAPEDIT.1728"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "59351507c781b4605833c3592c1d472a"
requested_at: "2026-12-29T01:08:56Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The cliff west of Fornost's gate stands no higher than 30 m"}
topic_plan: "self"
fast_check: "test_fornost_cliff.py"
deep_check: "picture of the reported view on the new bake"
landed: "27811143c17d 2026-12-30"
landed_work: "e398ef2c61b6"
visual_proof: {"landed": "27811143c17d 2026-12-30", "scope": "28d202c092d57ee1af72e81ea31c5d2ea26c5151afda0635129c917e51de6338", "cameras": ["3854|3324.25:204.42:-300.99:284:36.4"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1728/6a672bad9e65ed796bf6471ce2962d173d3e299c3dadedbfddebb2807cd81527-2026-12-30-3854-player.png", "<keep>/finds/after-pictures/MAPEDIT.1728/0efca9d6c8fc31921e8a888a1d77c50852057244b1c7ae6ea6b9ca36dbc5fab9-2026-12-30-3854-overview.png"], "condition": "The cliff west of Fornost's gate stands no higher than 30 m", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "3854-player: from the reported camera the cliff west of the gate is about a third of its former height and no longer towers over the town."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "e398ef2c61b6", "verdict": "land", "check": ["test_fornost_cliff.py"], "source": "storage/tmp/hardening/review-fornost.md", "landed": "27811143c17d 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-30"
---

# MAPEDIT.1728 — Oww, this is way too high!

## Request and captured context

```json
{
  "context": {
    "current_room": "3854",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3854"
  },
  "created_at": "2026-12-29T01:08:56Z",
  "description": "Oww, this is way too high!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 161022,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 284,
      "looking_down_degrees": 36.4,
      "position": [
        3324.25,
        204.42,
        -300.99
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "59351507c781b4605833c3592c1d472a",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -12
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
          217,
          -12,
          0
        ]
      },
      "key": "mume:8172304",
      "map_id": "3854",
      "mmapper_cell": [
        217,
        -12,
        0
      ],
      "name": "By the Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:09:03.062Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks west-northwest (heading 284°, north is 0°, east is 90°) and tilts down about 36° from an elevated position, with a 40° field of view. The viewed room is By the Gate (map id 3854). Its display position (217, -12, 0) does not match the camera position (3324, 204, -301), so the picture may show a different area than the captured room. This is a guess.

**2. What is drawn:**
- **Ground:** Grey-green grass at the lower left and far right. Pale grey-beige paving runs through the centre and right, and a lighter flagstone band crosses the middle.
- **Tall dark wall:** A very tall, dark grey block or cliff fills the upper left. It has stepped, layered strips and tan top edges, and it rises several times above the roofs. It is the most dominant object in the picture.
- **Buildings:** Two-storey houses with tan or brown pitched roofs, grey stone walls and small dark windows, grouped in a dense town block in the centre and right.
- **Walls and towers:** A low crenellated stone wall runs along the lower right edge. Two round stone towers stand near the left-centre, and a low walled grassy courtyard sits at the right.
- **Props:** A dark red object near the centre-left, possibly a cart or stall. A stone structure is at the lower right.
- **Labels:** None in the 3D view. Town names appear only on the minimap.

**3. What looks wrong:** The request says the view is too high. The tall dark wall at the upper left, roughly 5 or more times the height of the houses, looks like the piece that is too high, and it should probably be the height of a normal town wall. Also seen: the wall's stepped slabs look stacked and separated, which could be a layering or geometry artefact (guess).

**4. Likely target:** The tall dark wall piece in the upper left, probably part of the town's outer structure near By the Gate (3854). Confidence is low to moderate, because the camera position does not match room 3854's coordinates and no other rooms were captured.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The cliff west of Fornost's gate stands no higher than 30 m (it was 91 m)

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1728.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · e398ef2c61b6 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: e398ef2c61b6
- verdict: land
- check: test_fornost_cliff.py
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-fornost.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-30: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1728/6a672bad9e65ed796bf6471ce2962d173d3e299c3dadedbfddebb2807cd81527-2026-12-30-3854-player.png
- <keep>/finds/after-pictures/MAPEDIT.1728/0efca9d6c8fc31921e8a888a1d77c50852057244b1c7ae6ea6b9ca36dbc5fab9-2026-12-30-3854-overview.png

## Independent review 2026-12-29 · e398ef2c61b6 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: e398ef2c61b6
- verdict: land
- check: test_fornost_cliff.py
- source: storage/tmp/hardening/review-fornost.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
