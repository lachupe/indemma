---
id: "MAPEDIT.1444"
kind: "mapedit"
status: "blocked"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "7d808e49e7fcda95792f3c40863ba773"
requested_at: "2026-12-12T02:15:35Z"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "f1df2407-6f61-43c6-8722-69d60e8f1e71", "mapedit-1444"]
stage: "in-progress"
branch: "feat/rivendell-homes-1444-1223"
worktree: "mume3d-homes-1444"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "feat/rivendell-homes-1444-1223", "started": "2026-12-24T04:43:44Z"}
---

# MAPEDIT.1444 — We need much, much better elven roofs

## Request and captured context

```json
{
  "context": {
    "current_room": "8044",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8044"
  },
  "created_at": "2026-12-12T02:15:35Z",
  "description": "We need much, much better elven roofs",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 120436,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 328.3,
      "looking_down_degrees": 26.4,
      "position": [
        5836.39,
        18.28,
        -79.01
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "7d808e49e7fcda95792f3c40863ba773",
  "rooms": [
    {
      "authored": {
        "centre": [
          389,
          -27
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          389,
          -27,
          -2
        ]
      },
      "key": "mume:72436",
      "map_id": "8044",
      "mmapper_cell": [
        387,
        -25,
        0
      ],
      "name": "Trail through a Pine Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-12T02:15:42.598Z"
  }
}
```

## What the picture shows

**View:** The camera sits high and to the south-east of the scene, looking north-west (heading 328.3°) and tilted down about 26°, with a 40° field of view. The viewed room is 8044, "Trail through a Pine Forest". The camera position is in a different frame from the room's display position (about 5836, 18, -79 against 389, -27, -2), so the room's location in the picture is a guess.

**What is drawn:**
- **Ground:** olive-green grass across most of the view. A brown dirt track runs diagonally from the lower centre toward the upper right, with a second track curving left. Grey-brown cobbles cover the right-hand plaza.
- **Central building (left-centre):** a large building with beige stone-and-timber walls and a dark wooden lower section. Its roof is a pyramid with grey-beige striped shingles, a tall finial, and dark eave edges. A second pyramid roof overlaps it behind.
- **Right side:** a white plastered building with arched windows, a second pyramid roof, and a dark gate. Stone walls run along the plaza.
- **Far back:** a pale, spired pagoda-like structure, with a white wall and a brown bank along the horizon.
- **Props:** clipped round-canopy trees, bushes, a grey slab, small figures on the path and plaza.
- **Foreground bottom-left:** a translucent white tent-like roof.

**What looks wrong against the request ("much, much better elven roofs"):**
- The roofs are plain, flat-faced pyramids with simple stripe textures. They have no curved or upswept eaves, layered tiers, or carved detail, so they do not read as elven.
- The two big pyramid roofs in the centre interpenetrate each other.
- **Also seen:** a translucent white tent-like roof in the bottom-left corner; a grey wedge-shaped slab beside the white building on the right; the brown bank at the far left and along the horizon; the trees are round and bushy, not pines, which conflicts with the room name.

**Likely target:** room 8044, "Trail through a Pine Forest", most likely the central pyramid-roofed building (fairly confident about the building; less sure whether the room is this one).

_Read at intake on 2026-12-12 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1444.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.407 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Rivendell's 24 planned rooms wear the new elven roofs; 30 player homes there still wear the old one-cell pyramid (LegendHouse lid, rv1129_roof_square), and elven places other than Rivendell and the Grey Havens keep old lids. No unused elven roof model helps and no new one is needed: House kit has to plan roofs for the homes (tools/house_lab/elven_roofs.py, src/runtime/houses). Nothing changed, no commit (base 240a21927b). No picture taken. Views: home-roof:105212:orbit:0:0.8:40, home-roof-s:101336:orbit:180:0.6:40

## Status 2026-12-23

Looked into today; it waits on FEAT.407, House kit: the elven roofs of the player homes.

## Independent review 2026-12-24 · f23a55cb7b · Independent reviewer a35795ca

- reviewer: Independent reviewer a35795ca
- day: 2026-12-24
- sha: f23a55cb7b
- verdict: land
- check: test_family_parts.py
- source: storage/topics/feat-633/review-43/claude-1221/review-homes-1444.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a
