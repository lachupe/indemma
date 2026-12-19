---
id: "MAPEDIT.1468"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5d6272b58dc84eb10264eff639df4b6d"
requested_at: "2026-12-17T22:10:39Z"
verification: {"visual": "Reported room is normal size"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "mapedit/1461-1468-pre13h-batch-1219@4d0c9836cb13407e6759ab47e01b1af603ccc2ed"
stage_note: "NEEDS BAKE; quick_gate --landing PASS (2/2 Godot, 673 Python), handover_check OK"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-19T12:34:59Z"}
---

# MAPEDIT.1468 — this room MUST be of normal size, at least not much

## Request and captured context

```json
{
  "context": {
    "current_room": "37201",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "37201"
  },
  "created_at": "2026-12-17T22:10:39Z",
  "description": "this room MUST be of normal size, at least not much",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 20906,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.4,
      "looking_down_degrees": 54.1,
      "position": [
        1625.25,
        193.48,
        2763.25
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "5d6272b58dc84eb10264eff639df4b6d",
  "rooms": [
    {
      "authored": {
        "centre": [
          128,
          -202
        ],
        "frame": "space:moria",
        "size": [
          1,
          5
        ],
        "storey": 14
      },
      "display": {
        "frame": "space:moria",
        "position": [
          128,
          -202,
          14.5
        ]
      },
      "key": "mume:7771581",
      "map_id": "37201",
      "mmapper_cell": [
        127,
        -193,
        0
      ],
      "name": "Chamber of Mazarbul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T22:10:47.040Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost due north (heading 2.4°) from above and well up, tilted about 54° down. The scene is dark, with the surrounding rock and unlit ground near black. The viewed room is most likely Chamber of Mazarbul (map id 37201). The captured data places it at the far end of a large camera offset, so this is a guess, not confirmed.

**What is drawn:**
- **Centre-left, the probable viewed room:** a small square chamber with grey-brown brick walls and a brick floor. A downward arrow sits on its north wall near the top. A dark doorway or gap is at its south side, and a short opening joins it to the long corridor on its east.
- **Right of centre:** a long north-south hall with pale grey tiled floor, bounded by low stone walls. Gold labels "D" (north-east, near a side room) and "A" (south-east) are drawn in the view.
- **Top-right:** a small side room with a downward arrow, joined to the hall by a short opening.
- **Upper-left:** a long east-west corridor with brick floor, scattered rubble or dark pits, and a dark wavy strip across its floor.
- **Bottom-left:** a large room with an upward arrow and a wavy dark path along its inner edge.
- **Bottom-centre:** a wall section with openings running along the bottom edge.
- No figures are visible. Walls are light grey-stone and mostly clean.

**What looks wrong against the request:** The request says the room must be of normal size and not much smaller. The small chamber is about 135 px wide, against roughly 110 px for the hall. It looks slightly wider than the corridor, not undersized, so I cannot confirm the size complaint from the picture alone. If the complaint is that it is too small, the room is likely the one to compare against the hall width.

**Also seen:** The walls of the small chamber have a visible seam where they meet the hall. The dark wavy strip in the upper corridor reads as a floor feature, not an exit.

**Likely target:** Chamber of Mazarbul (37201), the small brick room in the centre-left, at medium confidence (about 60%). The reason is the downward arrow and its position near the view centre. Confidence is low on the size point itself.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported room is sized to normal size via place_by_hand.py.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1468.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
