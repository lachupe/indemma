---
id: "MAPEDIT.1617"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "2985f5ee86e0d1398e6f592b5feb1891"
requested_at: "2026-12-29T00:16:05Z"
reporter: "86c4c606"
verification: {"visual": "From 7487 the bridge at Rivendell reaches firm ground on both sides of the valley."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:47Z"}
---

# MAPEDIT.1617 — the bridge still does not touche the other side of the valley

## Request and captured context

```json
{
  "context": {
    "current_room": "7487",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7487"
  },
  "created_at": "2026-12-29T00:16:05Z",
  "description": "the bridge still does not touche the other side of the valley",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 273180,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 9.2,
      "looking_down_degrees": 57.6,
      "position": [
        5756.08,
        56.69,
        700.97
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "2985f5ee86e0d1398e6f592b5feb1891",
  "rooms": [
    {
      "authored": {
        "centre": [
          386,
          -77.1666641235352
        ],
        "frame": "",
        "size": [
          1,
          0.666666984558105
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          386,
          -77,
          3.7596230506897
        ]
      },
      "key": "mume:3527910",
      "map_id": "7487",
      "mmapper_cell": [
        386,
        -77,
        0
      ],
      "name": "High Moors"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:16:11.740Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost due north (heading 9.2°, so north is near the top of the picture), tilted about 58° down from high above the ground, with a 40° field of view. The viewed and current room is High Moors (map id 7487), a hillside room with exits east and south. The bridge and valley lie north of the player's standing spot in the lower-middle of the screen.

**2. What is drawn:**
- **Bridge:** a long, pale beige-grey plank-like span running roughly north to south across the upper-middle of the picture, from the building plateau at the top down over dark teal water to about the centre.
- **Other side:** at the bridge's south end, a grey stone ledge or slab sits on the valley's south bank, with a dark water gap between it and the bridge end.
- **Building:** a green-roofed structure with a teal and gold dome on a flat plateau at the top, north of the bridge.
- **Water:** dark teal river filling the valley, with white foam and waterfall streams on the left and right sides of the bridge.
- **Cliffs:** brown rocky banks climbing on the left (west) and on the upper right.
- **Ground:** green grass covers the lower (south) and right (east) parts of the view. A pale stone path runs south at bottom centre.
- **Labels:** a floating "Rivendell" text label sits on the water to the right of the bridge.
- **Props:** scattered boulders and bushes on the grass; a small figure near the top right edge.

**3. What looks wrong:** The bridge's south end stops short of the south-bank ledge, leaving a visible gap of water. It should extend to touch the far side of the valley.

Also seen: the bridge appears to hover over the water without support at its south end. The grey slab on the south bank may be a separate piece not aligned with the bridge. The "Rivendell" label is drawn over the water.

**4. Likely target:** High Moors (7487), the viewed room, with the bridge piece in it. Confidence is moderate-high; the request matches the visible gap at the bridge's south end.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 7487 the bridge at Rivendell reaches firm ground on both sides of the valley.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1617.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
