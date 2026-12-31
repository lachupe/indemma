---
id: "MAPEDIT.1823"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit and map fixes"
request_id: "db03c0d9b3fa79bf2ffa772ed09e0752"
requested_at: "2026-12-30T21:51:41Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
review: {"reviewer": "independent reviewer of the Lorien branches", "model": "opus", "day": "2026-12-31", "sha": "25ef9db198ff", "verdict": "land", "check": ["test_frame_course.py", "test_hillside.py"], "remaining": "the look at the baked world", "source": "<storage>/topics/lorien-1230/REVIEW-3.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
stage: "handed-over"
branch: "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617"
worktree: "mume3d-hk-streams"
stage_note: "ready for coordinator; one joined bake branch"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Mapedit and map fixes", "machine": "archalpha", "worktree": "mume3d-hk-streams", "branch": "mapedit/lorien-whole-1231@e4ae573414b2919e164ff1e40162a0e14f0d1617", "started": "2026-12-31T03:34:25Z"}
---

# MAPEDIT.1823 — from this perspective you cannot tell at all, that this is a water body, it has its bed, it flows so

## Request and captured context

```json
{
  "context": {
    "current_room": "21973",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21973"
  },
  "created_at": "2026-12-30T21:51:41Z",
  "description": "from this perspective you cannot tell at all, that this is a water body, it has its bed, it flows somewhere",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 172392,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 171.6,
      "looking_down_degrees": 2.9,
      "position": [
        6381,
        0.57,
        1744
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "db03c0d9b3fa79bf2ffa772ed09e0752",
  "rooms": [
    {
      "authored": {
        "centre": [
          425,
          -144
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          425,
          -144,
          0
        ]
      },
      "key": "mume:6484931",
      "map_id": "21973",
      "mmapper_cell": [
        425,
        -144,
        0
      ],
      "name": "Fountain Stream"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:51:47.199Z"
  }
}
```

## What the picture shows

**View**
The camera stands low, about 0.6 units above the ground, and looks almost due south (heading 171.6°), tilted down about 3°. The viewed room is **Fountain Stream (map id 21973)**, which is also the current room. The player is at the room's position in the Lorien space.

**What is drawn**
- **Near ground (bottom of view):** a broad, flat, uniform blue-grey water surface fills the lower half. No bed, banks sloping under the water, or depth shading is visible.
- **Left and right edges:** sandy or gravel banks with low green bushes and reeds, some greyish stones.
- **Left foreground:** a flat, grey-brown plank or slab sits on the water surface, like a floating platform.
- **Middle distance:** a grey stone bridge with a balustrade runs across the view. The tooltip reads "Bridge (model:lorien_stone_bridge), running west-east."
- **Far distance:** large tree canopies in yellow-green, and angular grey-brown shapes behind the bridge that look like hills or structures.
- **Overlay text:** "In the shadow of a Bridge, 1 storey down."
- **Minimap:** Fountain Stream is highlighted, with bluish water cells nearby.

**What looks wrong against the request**
- **Water bed missing:** the water body at the bottom of the view shows no riverbed, banks or depth. It reads as a flat plane, which matches the request's complaint that the water body is not recognisable from here. The request says it should have a bed.
- **No flow:** nothing in the view shows current, so the request's "flows somewhere" is not conveyed. The water surface has no direction or texture.

Also seen:
- The grey floating slab on the left of the water looks like a loose piece that is not attached to a bank.
- The angular grey shapes in the background look overlapping or unclear, possibly hill or wall geometry.
- The stone boulder on the right bank sits oddly against the water edge.

**Likely target**
The request most likely points at **Fountain Stream (21973)**, specifically its water floor (the flat blue-grey plane at the bottom of the view). I am confident about the room. The exact piece is a reasonable reading of the picture, not certain.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 21973 at eye height the stream reads as water in a bed that runs on.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1823.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-31

31 Dec: stream courses inside places and water under bridges are built on mapedit/streams-in-places-1230 and reviewed: fix first (seating of banks and walls, one water room below another, tests). Being mended; needs the bake. Review: storage/topics/lorien-1230/REVIEW-STREAMS.md.

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_frame_course.py, test_hillside.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
