---
id: "MAPEDIT.1726"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"
request_id: "5602c2460a3e992d054278faf0fa6098"
requested_at: "2026-12-29T01:08:10Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported view shows the acceptance line met"}
topic_plan: "self"
fast_check: "the module of the changed bake step or data file"
deep_check: "picture of the reported view on the new bake"
landed: "59865cb23632 2026-12-30"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "hardening-swarm"]
stage: "in-progress"
branch: "fix/seen-after-bake2-1230"
worktree: "mume3d-hk-seen"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "machine": "archalpha", "worktree": "mume3d-hk-seen", "branch": "fix/seen-after-bake2-1230", "started": "2026-12-30T05:36:25Z"}
---

# MAPEDIT.1726 — anyways the city must be closer to the west. the tower on the hill to the west got to be smaller. th

## Request and captured context

```json
{
  "context": {
    "current_room": "3373",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3373"
  },
  "created_at": "2026-12-29T01:08:10Z",
  "description": "anyways the city must be closer to the west. the tower on the hill to the west got to be smaller. they have to be well sized to build one harmonic picture",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 255624,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 347.4,
      "looking_down_degrees": 22.1,
      "position": [
        3083.37,
        33.15,
        -45.13
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5602c2460a3e992d054278faf0fa6098",
  "rooms": [
    {
      "authored": {
        "centre": [
          218,
          -29
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          218,
          -29,
          2.4634850025177
        ]
      },
      "key": "mume:1685212",
      "map_id": "3373",
      "mmapper_cell": [
        218,
        -29,
        0
      ],
      "name": "Before the Gates of Fornost"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:08:16.437Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-east of the scene and looks north, slightly west (heading 347.4°), tilted about 22° down. It is well above the ground. The viewed room is 3373, "Before the Gates of Fornost", which is also the current room. The player seems to stand on the cobbled road at the bottom centre, where a cyan ring marks a spot.

**What is drawn:**
- **Left-centre, far:** a tall square stone tower with battlements, on a grassy hill. This is the tower the request means.
- **Left, middle distance:** a long rubble wall running down a slope toward the foreground, with a ruined dark-roofed building further left.
- **Centre-right, middle distance:** a tan walled fortification with crenellations and a small gatehouse. It is much smaller than the tower.
- **Centre:** a cobbled road running from the bottom of the view up toward the fortification.
- **Background:** distant grey-green hills with scattered boulders and ruins on the skyline.
- **Mid-ground:** a band of dark conifers on the right and a large round-crowned tree at lower right.
- **Labels:** a "Fornost" label floats over the left wall. The minimap at top right shows "Old Fornost" and "Fornost".
- **Ground:** pale dirt and sand with grass patches.

**What looks wrong against the request:**
- The tower on the west hill is too large. The request says it should be smaller, so it should be scaled down to fit the city's scale.
- The walled city and gate sit well east of the tower. The request says the city must be closer to the west, so the fortification should move toward the tower.

**Also seen:** the bug report box at the bottom contains the typed text that the request is written from. The rubble wall on the left slope seems to end abruptly near the tower base, which may be a seam or overlap, but I cannot confirm this from the image.

**Likely target:** room 3373, "Before the Gates of Fornost" (map id 3373). Confidence is high that the request concerns the west tower. Confidence is moderate that the city and gate position is the part to move. I cannot tell from the picture whether a separate city room is involved, and no other room was captured.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The user has a proposal, with pictures, for where the city and its west tower stand

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1726.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Review of edc17f631e: HOLD. The gap was measured on the town's east side; really 4.9 m (before 8.4), not 0.8. Being corrected and closed on fix/fornost-harmony-1726-1229.

## Independent review 2026-12-30 · 4a7947bc3097 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 4a7947bc3097
- verdict: land
- check: test_fornost_small.py
- remaining: none
- source: <storage>/tmp/hardening/review-1726b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Seen 2026-12-30

Main b144201cd4, pictures storage/rented/results/main-1230-054448-4067215/pics (fornost-south, fornost-sw, fornost-sw-far). The small city stands directly at the east foot of the hill with the watchtower on it, its gate towards the road, and the watchtower is small enough to fit the city. Still to judge by the user: the overall picture. Seen beside it: the large dark tower east of the road is taller than the whole city, and the cobbled road ends short of the gate with only a faint track between.

## Note 2026-12-30

House kit, 2026-12-30: picture on the landed bake from the user's stored camera, before and after: <storage>/topics/after-bake2-1230/fornost-before-after.jpg. The west tower is much smaller and the town stands against the western cliff. Still wrong: seen from 3373 the tower's foot hangs over the cliff edge, and the road ends short of the gate. Not closed; cause being sought.

## Note 2026-12-30

Castle parts on level land, road joined to the painted road, deck across the dike: on house-kit/next-bake-1230 @ 360a8ed323, for the next bake. Not seen in the game yet.
