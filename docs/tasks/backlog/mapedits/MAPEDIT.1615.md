---
id: "MAPEDIT.1615"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "4187054fa9e37048378701fc033db945"
requested_at: "2026-12-28T23:50:32Z"
reporter: "86c4c606"
verification: {"visual": "In 118067 the trunk goes through the middle of the platform; the way down and the nest stay free."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:43Z"}
---

# MAPEDIT.1615 — hmm, shouldthe trunk be in the center?

## Request and captured context

```json
{
  "context": {
    "current_room": "118067",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118067"
  },
  "created_at": "2026-12-28T23:50:32Z",
  "description": "hmm, shouldthe trunk be in the center?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 229898,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 205.8,
      "looking_down_degrees": 51,
      "position": [
        2902.59,
        27.31,
        675.46
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4187054fa9e37048378701fc033db945",
  "rooms": [
    {
      "authored": {
        "centre": [
          207,
          -78
        ],
        "frame": "space:at-a-large-mighty-oak",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          207,
          -78,
          2.54721736907959
        ]
      },
      "key": "mume:11422820",
      "map_id": "118067",
      "mmapper_cell": [
        205,
        -78,
        1
      ],
      "name": "Tree Top"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T23:50:39.485Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high and well above the room, looking down at about 51°. Its heading is 205.8°, so it looks roughly south-southwest, with north at the top of the map. The player is in Tree Top (map id 118067), which is also the viewed room. The exit list shows only "down".

**2. What is drawn:**
- **Ground:** A large circular platform of pale tan wooden planks, laid in radiating spokes from a small hub near the centre-left of the view. The hub has dark cracks around it.
- **Edge:** A low rail fence of dark posts and branches runs around the platform's rim, mostly on the far (south) side and along the left and right edges.
- **Trunk:** A tall, dark grey cylinder with a flat, tan-coloured top, standing on the platform to the right of the hub and farther from the camera. A "Tree" label is shown over it.
- **Nest:** A round bird nest with eggs on the platform, east of the trunk, on the near right.
- **Figure:** A dark, hunched figure stands near the hub, close to the camera side.
- **Surroundings:** Dense green brushwood and trees fill the left and right sides and the background. Leaves lie on the planks.
- **Also seen:** A small square patch of ground with a "Q" marker floats below the platform's near edge, detached from it. Loose leaf shapes hover above the planks.
- **UI:** A "bug report" box contains the request text. The minimap is at top right.

**3. What looks wrong against the request:** The request asks whether the trunk should be in the centre. Yes: the trunk sits off-centre, south-west of the platform's radial hub, and the hub is the apparent centre of the platform. It should probably stand at the hub, which the request implies. The room text describes "the rough, dark brown bark" of an "old tree" that offers handholds, so a central trunk fits the description.
- Also seen: the detached floating ground square near the bottom-left edge, the hovering leaves, and the trunk's grey, blocky shading, which looks unlike bark.

**4. Likely target:** Tree Top, map id 118067, the trunk prop in that room. I am fairly confident (about 80%) because the request names the trunk and this is the only room captured. The floating patch and leaves are less certain and may be unrelated.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In 118067 the trunk goes through the middle of the platform; the way down and the nest stay free.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1615.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Picture check 2026-12-29

Picture check on mapedit/last-1229, 2026-12-29 (storage/rented/results/mapedit-last-1229-1229-115807-946422/f118067.png): the trunk stands in the middle of the deck, beside the hatch and the nest.
