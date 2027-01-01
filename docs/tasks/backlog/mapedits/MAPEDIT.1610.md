---
id: "MAPEDIT.1610"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedit and map fixes"
request_id: "c7f9aa8436bdca9ed721e36c6d8d4e42"
requested_at: "2026-12-29T00:10:32Z"
reporter: "86c4c606"
verification: {"visual": "The building north of 5705 shows an open doorway to 5704; its smeared look is described with a model proposal."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
stage: "in-progress"
branch: "mapedit/1610-temple-1231"
worktree: "mume3d-me-heap"
stage_note: "not fixed before; picture of main 2081f0838b 2026-12-31 shows the same model with no south door"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Mapedit and map fixes", "machine": "archalpha", "worktree": "mume3d-me-heap", "branch": "mapedit/1610-temple-1231", "started": "2026-12-31T09:25:09Z"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "7c9c9544-631c-59f0-8b4a-404938212f80", "Mapedit and map fixes", "Ten map edits 1227"]
review: {"reviewer": "independent reviewer a20f685b0c844f722", "model": "opus", "day": "2026-12-31", "sha": "a824a8da8750", "verdict": "land", "check": ["test_ruined_temple.py"], "remaining": "five Godot smokes and pictures of the final model; lands with the next planned bake", "source": "<storage>/topics/mapedits-1231/REVIEW-1610.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
---

# MAPEDIT.1610 — The model needs a complete reshape :( smeared. And there is no exit north from this room

## Request and captured context

```json
{
  "context": {
    "current_room": "5705",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5705"
  },
  "created_at": "2026-12-29T00:10:32Z",
  "description": "The model needs a complete reshape :( smeared. And there is no exit north from this room",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 224502,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.3,
      "looking_down_degrees": 19.8,
      "position": [
        4780.18,
        14.84,
        660.49
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c7f9aa8436bdca9ed721e36c6d8d4e42",
  "rooms": [
    {
      "authored": {
        "centre": [
          325,
          -75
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
          325,
          -75,
          1.5552818775177
        ]
      },
      "key": "mume:8937068",
      "map_id": "5705",
      "mmapper_cell": [
        325,
        -75,
        0
      ],
      "name": "Among the Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:10:38.360Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the ruin, about 4780 east and 660 south in display frame, looking north (heading 2.3°, so essentially straight north) and tilted down about 20°. It is at moderate height, looking over the grass toward the ruins. The player stands in the viewed room, Among the Ruins (map id 5705), in the foreground centre, marked by a cyan ring on the ground.

**What is drawn:**
- **Ground:** Green grass covers the whole room. Small brown flagstones run in a line from the centre-right toward the east edge.
- **Ruin (north, far):** A large grey-brown stone building with a dome, a bell-tower cupola on top, and a second lower dome to its front-right. Its left (west) side is broken into rubble walls with a dark arched opening. The south face toward the player is mostly plain wall with no clear doorway.
- **Props:** Dark grey boulders scattered around the player (left, centre-left, near the bottom). A dark stone pillar or stump stands south-centre. A short dark cylinder sits lower left. A dead or dark tree stands near the upper left.
- **Terrain:** Pale rocky outcrops and cliffs at the far right and far left. Trees along the left and right edges. A pale lake or water shows far back, top centre-left.
- **Labels:** A bug-report box at bottom centre reads "...meared. And there is no exit north from this room." The room header reads "Among the Ruins #5705".

**What looks wrong against the request:**
- The request says there is no exit north from this room. The room text lists "Exits: north, south, west, down," so the map data has a north exit. The ruin is also described as rising "to the north of you." The north side of the room has open grass leading toward the building, but no clear doorway or opening is visible in the south-facing wall. This suggests the north exit has no passage model (guess).
- The request says the model needs a complete reshape and is smeared. The building looks like a coherent, blocky model. I cannot confirm any smearing from the picture. Rubble walls near the west side look flatter and more irregular than the rest (guess).

**Also seen:** Dark boulders and the stump may sit on or partly into the ground. Nothing else clearly broken is visible.

**Likely target:** Room 5705, Among the Ruins. Confidence is high for the room. Confidence is moderate that the north-side building entrance is the piece in question.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The building north of 5705 shows an open doorway to 5704; its smeared look is described with a model proposal.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1610.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of mapedit/last-1229@7a0509cf91 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1610, m1610e: same model, no south door; the ticket was never fixed (storage/mapedits-1229/notes-B.md). In work now.

## First look 2026-12-31

Own model built, mapedit/1610-temple-1231 @ 639e66a0ac; pictures sent to the user, waits for their look. Open: from the south it looks nearly whole, the collapse is at the back. Not reviewed, no landing gate yet.

## Independent review 2026-12-31

Reviewed LAND at a824a8da87 (storage/topics/mapedits-1231/REVIEW-1610.md). Condition: Godot smokes and pictures of the final SHA. data/model_doors.json is read by many bake steps: goes with the next planned bake, never on its own.

## Independent review 2026-12-31 · a824a8da8750 · independent reviewer a20f685b0c844f722

- reviewer: independent reviewer a20f685b0c844f722
- model: opus
- day: 2026-12-31
- sha: a824a8da8750
- verdict: land
- check: test_ruined_temple.py
- remaining: five Godot smokes and pictures of the final model; lands with the next planned bake
- source: <storage>/topics/mapedits-1231/REVIEW-1610.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## In the bake branch 2027-01-01

Merged into integration/town-bake-1231 at aacdb21616. Its Python tests pass there. Left: entrance_models, doorway_openings, door_leaf_fit, door_both_sides and stand_ins smokes, pictures after the bake.
