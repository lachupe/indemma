---
id: "MAPEDIT.1818"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7cbb58a85694d46c2da6a22053dc4981"
requested_at: "2026-12-30T21:49:06Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "a481c43ca9a8 2026-12-31"
landed_work: "e4ae573414b2"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "ae609be3bc94e8ec1", "model": "opus", "day": "2027-01-01", "sha": "89fa1e415312", "verdict": "land", "check": ["frame_shore_smoke", "test_frame_course.py"], "remaining": "scripts_compile, instance_surround and shader_compile at the landing commit; bake; pictures of 22009, 21966, 21959", "source": "<storage>/topics/town-reports-1231/REVIEW-banks.md", "landed": "a481c43ca9a8 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
stage: "shots"
stage_note: "Missing to close: the rest of the work: scripts_compile, instance_surround and shader_compile at the landing commit; bake; pictures of 22009, 21966, 21959; a review of what landed (it judged 89fa1e415312, the work is e4ae573414b2); the picture check (the request stores a camera)"
---

# MAPEDIT.1818 — two water rooms are full square, and then there is one real silly terrain water

## Request and captured context

```json
{
  "context": {
    "current_room": "22009",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "22009"
  },
  "created_at": "2026-12-30T21:49:06Z",
  "description": "two water rooms are full square, and then there is one real silly terrain water",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 233088,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 135.5,
      "looking_down_degrees": 31.8,
      "position": [
        6323.85,
        28.83,
        1691.46
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7cbb58a85694d46c2da6a22053dc4981",
  "rooms": [
    {
      "authored": {
        "centre": [
          423,
          -143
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
          423,
          -143,
          0
        ]
      },
      "key": "mume:4637073",
      "map_id": "22009",
      "mmapper_cell": [
        423,
        -143,
        0
      ],
      "name": "At the Home of Celeborn and Galadriel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:49:12.879Z"
  }
}
```

## What the picture shows

**View:** The camera looks south-east (heading 135.5°, between south and east), tilted about 32° down, from high above the ground. The player's room is At the Home of Celeborn and Galadriel (map id 22009), and the view is centred on it.

**What is drawn:**
- **Ground:** Mostly olive-green grass in the centre and foreground, with a brownish wooden-plank deck at the lower left.
- **Water:** A dark teal water area fills the middle distance, arranged as flat, sharp-edged square tiles laid over the grass. It sits north-east of the viewer, between the building and the tree trunk.
- **Building:** A large grey-slate roofed house runs along the left (north-east side of the view), with pale eaves and a wooden deck beneath it.
- **Tree:** A huge grey trunk rises through the centre-right, with a white spiral staircase wrapping around it on the right (south-west side of the view).
- **Props:** A raised wooden platform with a ladder stands mid-left. A small white fountain sits in the lower left, and a few small figures and bushes are scattered around.
- **Labels in the 3D view:** Yellow letters "A", "E" and "S" float on the ground, with a small up-arrow near "E". The exit bar reads "Exits: north, east, up".

**What looks wrong against the request:**
- The water tiles are flat, full-square panels sitting on top of the grass. The request says two water rooms are full square, which matches this look. The request says one real terrain water is "silly", so it should be shaped by the ground rather than placed as a flat square over it. The water here looks like the square-panel kind, not shaped terrain.
- **Also seen:** The yellow "A", "E" and "S" labels are exit markers. The "S" label sits on the ground while the room has no south exit listed, so it may be a stray marker.

**Likely target:** Only room 22009 was captured, so I cannot confirm which two rooms are the square-water ones or which one is the terrain water. The square water patches around this room are the most likely subject (medium confidence). I cannot identify the other rooms from this context.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- At 22009 no water room is drawn as a full square; the water runs in one stream bed.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1818.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-31

31 Dec: stream courses inside places and water under bridges are built on mapedit/streams-in-places-1230 and reviewed: fix first (seating of banks and walls, one water room below another, tests). Being mended; needs the bake. Review: storage/topics/lorien-1230/REVIEW-STREAMS.md.

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_frame_course.py, test_frame_land.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2026-12-31

21966 and 21959 from above and at eye level on 731735053e: NOT right. The stream turns now, but its banks have square corners, bare brown rectangles and bright green faceted patches that do not match the ground. (storage/topics/town-reports-1231/pics-main/lorien-bridge.png, gap-21959.png)

## Independent review 2027-01-01 · 89fa1e415312 · ae609be3bc94e8ec1

- reviewer: ae609be3bc94e8ec1
- model: opus
- day: 2027-01-01
- sha: 89fa1e415312
- verdict: land
- check: frame_shore_smoke, test_frame_course.py
- remaining: scripts_compile, instance_surround and shader_compile at the landing commit; bake; pictures of 22009, 21966, 21959
- source: <storage>/topics/town-reports-1231/REVIEW-banks.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
