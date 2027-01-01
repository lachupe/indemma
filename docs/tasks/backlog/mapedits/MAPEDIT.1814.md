---
id: "MAPEDIT.1814"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7fe704819410e46d6fe2558e7655226a"
requested_at: "2026-12-30T18:41:04Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "10947ad3"
track: "Bugfixing"
topic_plan: "self"
fast_check: "offline measure of the model against the ground and the opening, and the gem tests"
deep_check: "the request camera and 8345 facing west after the bake"
landed: "a0891bc70182 2026-12-31"
landed_work: "e4ae573414b2"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "Mapedit and small map fixes"]
review: {"reviewer": "a4eacf8ef167927ff", "model": "opus", "day": "2027-01-01", "sha": "7905a77fa829", "verdict": "land", "check": ["test_land_rock_surfaces.py"], "source": "<storage>/topics/town-reports-1231/REVIEW-landed.md", "landed": "a0891bc70182 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
visual_proof: {"landed": "a0891bc70182 2026-12-31", "scope": "7ef1f6880ec74b50509ce1b5a6abe383a4ef78e3ee4146431930ce7ca4b38863", "cameras": ["8345|6931.92:62.48:262.8:122.4:15.9"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1814/53c4ddb4b02e961d3bd49f8be81642bdc1d52b4a5daffc35dfe00c1205e8d11d-2027-01-01-8345-player.png", "<keep>/finds/after-pictures/MAPEDIT.1814/23b5a1388fdb98ad7fc8ffd1532156de1de6d9d5bab77b40c672013e450bfef2-2027-01-01-8345-overview.png"], "condition": "Check every requested change in the reported room and inspect the whole room", "head": "7905a77fa82959a10b1dc2a5e556a89c298800b7", "reason": "yes: the gate is smaller, flat at the top, in light grey mountain rock, and the dark peak toward this side is gone (8345-player)"}
closed: "2027-01-01"
---

# MAPEDIT.1814 — wolfgate needs to be a bit smaller, i would even say, inverted over Y axis, so that it is not that p

## Request and captured context

```json
{
  "context": {
    "current_room": "8345",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8345"
  },
  "created_at": "2026-12-30T18:41:04Z",
  "description": "wolfgate needs to be a bit smaller, i would even say, inverted over Y axis, so that it is not that peaky on this side",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 282580,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 122.4,
      "looking_down_degrees": 15.9,
      "position": [
        6931.92,
        62.48,
        262.8
      ]
    },
    "format": "webp",
    "height": 1080,
    "width": 1920
  },
  "request_id": "7fe704819410e46d6fe2558e7655226a",
  "rooms": [
    {
      "authored": {
        "centre": [
          462,
          -53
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
          462,
          -53,
          10.8967390060425
        ]
      },
      "key": "mume:15758418",
      "map_id": "8345",
      "mmapper_cell": [
        462,
        -54,
        0
      ],
      "name": "At the Wolf Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.6.0",
    "world_key": "",
    "received_at": "2026-12-30T18:41:11.317Z"
  }
}
```

## What the picture shows

**View:** The camera stands low on the rock slopes, looking southeast (heading 122.4°, between east and south) and tilted down about 16°, at height y≈62. The viewed room is At the Wolf Gate (map id 8345), which has exits east and west.

**What is drawn:**
- **Ground:** Grey stone cliffs fill the foreground and both sides. A pale dirt track winds up the centre-left, passing a small figure (likely the player) near the middle.
- **Central feature (right of centre, mid-to-foreground):** A tall dark grey block with a stepped, slightly overhanging top slab. Its bottom edge sits near ground level with a dark shadow beneath. This is the most likely "wolf gate" structure.
- **Right:** A large pale grey wedge with a sharp angled edge, rising behind the dark block.
- **Left:** Tan and brown rock spires clustered on the slope, and a grey cliff face.
- **Distance:** A flat green-grey plain with a lake or river, a dark blue-grey tower, a ruined structure on the left, and the "Mirkwood" label drawn over the plain.
- **Sky:** Pale blue. Thin yellow lines and a yellow arrow cross the scene, probably exit or path markers.

**What looks wrong against the request:** The request asks that the wolf gate be smaller and flipped over the Y axis so the peak is not on this side. The dark block's top is the peaked, overhanging part visible here, so it should be smaller, and mirrored or turned about its upright axis. I can't confirm the exact shape from this angle.

**Also seen:** The yellow marker lines look like floating exit arrows rather than attached geometry. The dark block's base seems to hover slightly above the rock. The chat log shows several queued mapedit "add a picture" requests, which are unrelated to the model.

**Likely target:** At the Wolf Gate (map id 8345). Confidence is high for the room. Confidence is moderate that the dark central block is the piece meant by "wolfgate," since the bug-report text and framing point to it.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Wolf Gate model at 8345 west is a bit smaller than today.
- Seen from the request's camera, the side toward the viewer is no longer the sharp, peaked one. Y is the upright axis in the game, so
  "inverted over Y axis" is read as mirrored left to right or turned round, never upside down; the refiner picks which by the picture.
- The gate still faces 8345 west and its door still opens there.

The model is `gem.goblin-town` in data/overlays/gems_hand.json (`turn` and `scale` are both "auto"): a hand layer, so it needs a bake.
It goes with the next planned bake, never one of its own.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1814.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

Capture rooms: 8345

## User's word 2026-12-30

Asked "Should I take the Wolf Gate from Bugfixing and build it?", the user: "Yes, please". Taken by Mapedit and small map fixes.

## The user's shape 2026-12-30

The user, 2026-12-30, on the outline: "Right now wolf gate entrance is like /-|" and "It could be |-\". Read as: mirror the model left to right (sloped and upright side swap), a bit smaller, the door still on 8345 west. This settles the open choice in the acceptance: mirrored, not turned round.

## Correction 2026-12-30: the sketch is the side profile

The note "The user's shape" read the sketch as left and right; that was this session's misreading, not the user's words. Measured on the model: from the side (door left, back right) its top rises from 7.8 to 11.35 model units and ends in an upright back, which is "/-|"; from the front it is nearly a box. So "|-\" = tall over the door, falling to the back, a bit smaller, the door still on 8345 west. A left-right mirror does not give it; the rock is reshaped. Figures: <storage>/topics/mapfix-1230/wolf-gate-1814.md

## The user's texture 2026-12-30

The user, 2026-12-30: "Would be great to also apply the same texture as surrounding mountain!" Acceptance: the rock of the gate wears the rock of the mountain round it, same scale and tone; the masonry, steps and door keep their own look.

## Built 2026-12-30: leaned and smaller

Built on mapedit/1814-wolf-gate-1230 at c1e44be8024df48adb6e9bf4a39955f77a85aa19; not baked, not seen in Godot. Outline |-\ from the north, door still on 8345; the rock faces wear the land's rock. Offline figures against today's land:

| | Before | After |
|---|---|---|
| Width x height x depth, m | 11.77 x 8.93 x 11.80 | 10.35 x 7.71 x 11.80 |
| Door height, m | 2.65 | 2.65 |
| Back outside the rock, m2 | 21.9 of 117.5 | 11.9 of 62.4 |
| North side outside the rock, m2 | 117.5 of 123.0 | 59.4 of 108.1 |
| Base over a drop of more than 1 m, m2 | 6.5 | 0 |
| Deepest drop under the base, m | 9.4 | 0.6 |
| Pixels from the request camera, 960x540 | 23,912 | 6,418 |
| Pixels from 8345 | 33,648 | 29,711 |

Undo: in data/overlays/gems_hand.json set gem.goblin-town's piece back to `icons_goblin_town_wolfs_gate`, then bake.

Unverified: the look after a bake, and the tone against the cliff (about 15% lighter in an offline drawing). The model file is not in the store yet.

## User's word 2026-12-30 on the picture

Shown the before and after drawing (wolf-gate-1814-new.png) and asked about the store and the handover, the user: "Land new wolf gate".

## Independent review 2026-12-30 · cd9a44e47621 · a9e353125b4e8cc32

- reviewer: a9e353125b4e8cc32
- model: opus
- day: 2026-12-30
- sha: cd9a44e47621
- verdict: land
- check: test_land_rock_surfaces.py
- source: <storage>/topics/mapfix-1230/review-1814.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## After the bake

Pictures: the request camera, 8345 facing west, and from the south (an old open wedge in the flat side wall now ends about 1.1 m higher; does the mountain cover it?); the tone of the rock against the cliff. Then retire the old model Goblin_Town_Wolfs_Gate from the release list only: its .glb must stay in the store, because the new gate's picture is taken out of it (FIX.2397).

## Picture of the baked world, 2026-12-31

8345 on 731735053e: the gate is smaller, flat-topped and in the rock of the mountain, as the user approved ("Land new wolf gate"). Sent to the user. (storage/topics/town-reports-1231/pics-main/wolfgate-west.png)

## Independent review 2027-01-01 · 7905a77fa829 · a4eacf8ef167927ff

- reviewer: a4eacf8ef167927ff
- model: opus
- day: 2027-01-01
- sha: 7905a77fa829
- verdict: land
- check: test_land_rock_surfaces.py
- source: <storage>/topics/town-reports-1231/REVIEW-landed.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2027-01-01: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1814/53c4ddb4b02e961d3bd49f8be81642bdc1d52b4a5daffc35dfe00c1205e8d11d-2027-01-01-8345-player.png
- <keep>/finds/after-pictures/MAPEDIT.1814/23b5a1388fdb98ad7fc8ffd1532156de1de6d9d5bab77b40c672013e450bfef2-2027-01-01-8345-overview.png
