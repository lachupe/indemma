---
id: "MAPEDIT.1729"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "701dd4156be1013ea4e9dba27e71ff8a"
requested_at: "2026-12-29T01:09:26Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported view shows the acceptance line met"}
topic_plan: "self"
fast_check: "the module of the changed bake step or data file"
deep_check: "picture of the reported view on the new bake"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
user_word: {"quote": "Close all this tickets", "day": "2026-12-29", "source": "Hardening session, answering the list of six", "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-29"
---

# MAPEDIT.1729 — The wall is exactly 1S of me, there should be no gap

## Request and captured context

```json
{
  "context": {
    "current_room": "3853",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3853"
  },
  "created_at": "2026-12-29T01:09:26Z",
  "description": "The wall is exactly 1S of me, there should be no gap",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 246944,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 250.4,
      "looking_down_degrees": 37.2,
      "position": [
        3098.93,
        48.25,
        -388.95
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "701dd4156be1013ea4e9dba27e71ff8a",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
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
          216,
          -12,
          0
        ]
      },
      "key": "mume:9103815",
      "map_id": "3853",
      "mmapper_cell": [
        216,
        -12,
        0
      ],
      "name": "Overgrown Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:09:33.261Z"
  }
}
```

## What the picture shows

**View**

The camera stands high and behind the player, looking west-southwest (heading 250°) and tilted down about 37°. The player is in **Overgrown Ruins (map id 3853)**, the only captured room. The player's figure stands on the flagstone courtyard at roughly the centre-left of the picture.

**What is drawn**

- **Ground:** a large grey-brown flagstone courtyard fills the centre and lower right. Grass patches lie along the far north edge. Dry sandy earth covers the upper left.
- **Walls:** a crenellated stone wall runs along the upper left and continues around the courtyard's far edge. A lower stone wall runs along the bottom left of the courtyard. A raised, flat-topped stone block sits further left.
- **Rubble:** a low heap of broken stone and rubble lies along the north (right, far) edge of the courtyard.
- **Buildings:** a round tower with crenellations and a conical roof stands on the upper left. A slate-roofed stone building stands on the right (east side), with a stair running up its side.
- **Cliff:** a dark, sheer cliff fills the upper background, matching the room text about a black cliff to the west.
- **Props:** a glowing cyan water pillar or fountain stands on the far right. A hexagonal stone platform sits at lower right. Shrubs are scattered across the courtyard. A small iron grate lies near the cliff base.
- **Figure:** the player stands on the flagstones with a teal glow at its feet.
- **Labels:** none in the 3D view.

**What looks wrong**

The request says the wall is exactly one step south of the player and there should be no gap. The picture does not clearly show a single wall with a gap at that spot. The lower-left wall segment appears to end short of the raised block, leaving an open strip of courtyard between them. This is a guess from the camera angle, since the view is foreshortened.

Also seen: the rubble heap on the north edge looks like a loose, unfinished boundary. The raised block on the left does not clearly line up with the courtyard wall.

**Likely target**

Room 3853 (Overgrown Ruins, key mume:9103815) is most likely the subject. Confidence is moderate. The gap is most likely the one between the lower-left courtyard wall and the raised block, south of the player. I cannot verify the exact tile from the picture alone.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The wall runs without a gap one step south of room 3853

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1729.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Closed on the user's word, 2026-12-29, unchanged: the grass strip south of 3851 and 119733 stays, since filling it changes the sizes agreed in MAPEDIT.911.

## Closed by the user, 2026-12-29

> Close all this tickets

Source: Hardening session, answering the list of six. Recorded by 46f91bd7-5e26-53a3-a65b-c0a9a926bf40.
