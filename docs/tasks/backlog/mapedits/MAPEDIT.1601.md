---
id: "MAPEDIT.1601"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit and map fixes"
request_id: "c4d4a505e63ff5241fa4b5e05a96bc5a"
requested_at: "2026-12-29T00:01:10Z"
reporter: "86c4c606"
verification: {"visual": "From 5104 the way 5103 north shows an opening at the play camera's distance."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
review: {"reviewer": "independent reviewer a00b6b6eda2bc6284", "model": "opus", "day": "2026-12-31", "sha": "e1cae20e2b10", "verdict": "land", "check": ["cave_cap_ways_smoke"], "remaining": "none in code; two more smokes once the bake branch is on main", "source": "<storage>/topics/mapedits-1231/REVIEW-1601.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "7c9c9544-631c-59f0-8b4a-404938212f80", "Mapedit and map fixes", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/1601-cave-way-1231@e25c8aff4f35e96b07f4be4cd32fdd0b8a1db769"
worktree: "mume3d-me-hedge"
stage_note: "ready for coordinator"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Mapedit and map fixes", "machine": "archalpha", "worktree": "mume3d-me-hedge", "branch": "mapedit/1601-cave-way-1231@e25c8aff4f35e96b07f4be4cd32fdd0b8a1db769", "started": "2026-12-31T11:04:25Z"}
---

# MAPEDIT.1601 — E N has no entrance from this distance

## Request and captured context

```json
{
  "context": {
    "current_room": "5104",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5104"
  },
  "created_at": "2026-12-29T00:01:10Z",
  "description": "E N has no entrance from this distance",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 151582,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 25.6,
      "looking_down_degrees": 36.7,
      "position": [
        3808.2,
        33.12,
        983.27
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c4d4a505e63ff5241fa4b5e05a96bc5a",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -94
        ],
        "frame": "space:weathertop-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          265,
          -94,
          0
        ]
      },
      "key": "mume:4644105",
      "map_id": "5104",
      "mmapper_cell": [
        265,
        -95,
        0
      ],
      "name": "Bend in the Long Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:01:16.717Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north, turned about 26° toward the east, and tilts down about 37°. It stands high above the floor. The viewed room is 5104, Bend in the Long Tunnel, which is the only captured room and matches the description in the top-left panel (exits east, south, west).

**What is drawn:**
- **Ground:** Dark brown, uneven rocky floor with flat stone patches, centred in the picture.
- **Walls, north side (far):** A large, rough grey-brown rock mass fills the upper middle. Several dark cave-like hollows are cut into its lower face on the right.
- **Walls, left and right (near):** Pale stone-brick walls run diagonally, forming an enclosure. The left wall is intact and runs toward the viewer. On the right, the wall stops short of the rock and leaves a gap near the rock face.
- **Props:** Fallen wooden timbers lie on the ground at the left edge.
- **Figure:** A small dark figure stands near the centre with a green selection ring. A second dark shape stands further right.
- **Labels:** Yellow floating letters "A" (left) and "D" (centre-right) appear in the 3D view.
- **Minimap:** Top right shows a corridor layout with yellow route lines. It is not part of the 3D scene.

**What looks wrong against the request:**
- The request says "E N has no entrance from this distance". The room's east exit is described in the text as a very low, small tunnel. In the picture, no clear opening is visible on the east side at this distance. The dark hollows in the rock face on the right look like the only candidate, and they are not framed as a doorway. This is a guess: the request's "E N" is unclear, and I cannot tell whether it refers to a room, the east exit, or the label "D".
- The text panel and the 3D view disagree on the east passage, so the east entrance may be missing or hidden in the 3D geometry.

**Also seen:** The rock mass overlaps and cuts into the wall tops on the right, and some wall sections appear to end abruptly without a clear join.

**Likely target:** Room 5104 (Bend in the Long Tunnel), with the east exit area as the most likely piece. Confidence is moderate for the room and low for the specific piece, because the request text is ambiguous.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 5104 the way 5103 north shows an opening at the play camera's distance.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1601.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of mapedit/last-1229@7a0509cf91 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1601: still no way in to be seen; the ticket was never fixed (storage/mapedits-1229/notes-B.md). In work now.

## Independent review 2026-12-31 · e1cae20e2b10 · independent reviewer a00b6b6eda2bc6284

- reviewer: independent reviewer a00b6b6eda2bc6284
- model: opus
- day: 2026-12-31
- sha: e1cae20e2b10
- verdict: land
- check: cave_cap_ways_smoke
- remaining: none in code; two more smokes once the bake branch is on main
- source: <storage>/topics/mapedits-1231/REVIEW-1601.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
