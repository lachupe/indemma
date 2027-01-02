---
id: "MAPEDIT.1821"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Pull"
request_id: "229ac1af996002120cbdef124fc43f81"
requested_at: "2026-12-30T21:50:46Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "864de26ea55d 2026-12-31"
review: {"reviewer": "independent reviewer of the Lorien round", "model": "opus", "day": "2027-01-01", "sha": "4e1fd8734fb4", "verdict": "land", "check": ["test_bridge_headroom.py", "bridge_arch_smoke"], "remaining": "lands with the bake; picture of the west foot", "source": "<storage>/topics/town-reports-1231/REVIEW-LORIEN-ROUND.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "Pull"]
stage: "handed-over"
branch: "integration/mapedit-bake-0102@6d5d9790390caac17fa577817455ec0b6c4cefd3"
worktree: "mume3d-me-banks"
stage_note: "ready for coordinator"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Pull", "machine": "archalpha", "worktree": "mume3d-me-banks", "branch": "integration/mapedit-bake-0102@6d5d9790390caac17fa577817455ec0b6c4cefd3", "started": "2027-01-02T01:25:40Z"}
---

# MAPEDIT.1821 — the bridge also lacks the textures, and some real surface

## Request and captured context

```json
{
  "context": {
    "current_room": "21966",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21966"
  },
  "created_at": "2026-12-30T21:50:46Z",
  "description": "the bridge also lacks the textures, and some real surface",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 173878,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 346.7,
      "looking_down_degrees": 25.8,
      "position": [
        6381,
        2.18,
        1760
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "229ac1af996002120cbdef124fc43f81",
  "rooms": [
    {
      "authored": {
        "centre": [
          425,
          -145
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
          -145,
          0
        ]
      },
      "key": "mume:5066816",
      "map_id": "21966",
      "mmapper_cell": [
        425,
        -145,
        0
      ],
      "name": "A Graceful Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:50:52.819Z"
  }
}
```

## What the picture shows

**1. View**
The camera stands at about (6381, 2.2, 1760) in the lorien frame, roughly two metres above ground. It looks almost due north (heading 346.7°, slightly west of north), tilted about 26° down. The viewed and current room is 21966, "A Graceful Bridge", which has exits east, south and west.

**2. What is drawn**
- **Foreground, near and low:** a pale beige balustrade runs across the whole width. It has thin, splayed spindle rails and two thicker square-topped posts, one left and one right of centre. Below it, a wide flat beige deck fills the bottom third of the picture with no visible stone pattern or grain. Faint seam lines cross it near the right edge.
- **Left, mid-distance:** a grey-brown paved path or stone tile area, textured.
- **Centre and far:** a blue lake or pond with a low, pale boulder and dense green shrubs on its near bank. Tall grey-trunked trees with yellow-gold foliage frame the scene.
- **Far centre:** a pavilion with a dark tiled roof, pale walls and a glass-looking front, plus a small white fountain or tiered structure to its left.
- **Ground beyond the railing:** textured olive-green grass.
- **Minimap (top right):** the current room's cell sits beside blue water tiles.
- **Bug-report box:** the text "…dge also lacks the textures, and some real surface" is typed into the field.

**3. What looks wrong against the request**
- The bridge deck, the flat beige surface under and in front of the railing, has no texture and reads as a bare, smooth slab. The request says it should have real surface texture (stone or paving).
- The railing itself is untextured pale material with no weathering or pattern, which may be part of the same issue.

Also seen:
- Seam lines on the deck near the right edge may be mesh joins or grey-slab artefacts.
- The minimap shows no obvious gaps.

**4. Likely target**
- Room 21966, "A Graceful Bridge" (map id 21966): high confidence, since it is the only captured room and the viewed room.
- The bridge deck and railing surfaces in the foreground are the most likely pieces the request refers to: high confidence for the deck, medium for the railing.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Graceful Bridge 21966 has a carved stone surface, and its paved path starts at its foot.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1821.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_bridge_hand_models.py, test_layout_ground_edges.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2026-12-31

21966 on 731735053e: white carved bridge with its own surface. Right. (storage/topics/town-reports-1231/pics-main/lorien-bridge.png)

## Independent review 2027-01-01 · 7905a77fa829 · a4eacf8ef167927ff

- reviewer: a4eacf8ef167927ff
- model: opus
- day: 2027-01-01
- sha: 7905a77fa829
- verdict: land
- check: test_bridge_hand_models.py
- source: <storage>/topics/town-reports-1231/REVIEW-landed.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2027-01-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the span is now carved white stone, but at its west foot a flat grass patch with cut edges lies over the deck and a white splinter sticks out, so the surface does not begin at the foot (21966-player, lower left)

Look at: room 21966, the west end of the deck, eye height

Pictures:
- <storage>/tmp/verify-0101b/tickets/MAPEDIT.1821/21966-player.png
- <storage>/tmp/verify-0101b/tickets/MAPEDIT.1821/21966-overview.png

## Independent review 2027-01-01 · 4e1fd8734fb4 · independent reviewer of the Lorien round

- reviewer: independent reviewer of the Lorien round
- model: opus
- day: 2027-01-01
- sha: 4e1fd8734fb4
- verdict: land
- check: test_bridge_headroom.py, bridge_arch_smoke
- remaining: lands with the bake; picture of the west foot
- source: <storage>/topics/town-reports-1231/REVIEW-LORIEN-ROUND.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
