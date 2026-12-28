---
id: "MAPEDIT.1569"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
request_id: "85cd922a73356552b60d149eb3564f26"
requested_at: "2026-12-27T00:22:56Z"
verification: {"visual": "115621 northern connection and return toward 105225"}
topic_plan: "self"
fast_check: "Compare room text, exits and hand placements for 115621 northern connection and return toward 105225"
deep_check: "Inspect both directions of 115621 northern connection and return toward 105225 against the combined layout"
review: {"reviewer": "review_bays and review_bays_fresh", "model": "Codex", "day": "2026-12-28", "sha": "4278fb7b8aa0", "verdict": "land", "check": ["test_layout_py_placement.py"], "remaining": "Check 105227 north and both doorways in the next bake.", "source": "storage/topics/rivendell-final-1228/ramp-review.md and ramp-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "handed-over"
branch: "integration/rv-stairs-1228"
worktree: "mume3d-rv-stairs-1228"
stage_note: "Gate passed 0a0de7898f. Painted arch and gallery supports seen in storage/topics/rivendell-final-1228/painted. Check staggered western trails and northern path in next package, including 115621 north, 105227 north, 105225 south and the two source doors."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rv-stairs-1228", "branch": "integration/rv-stairs-1228", "started": "2026-12-28T16:57:41Z"}
---

# MAPEDIT.1569 — This connection to the north is ... broken, special, is it even really needed like this?

## Request and captured context

```json
{
  "context": {
    "current_room": "115621",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115621"
  },
  "created_at": "2026-12-27T00:22:56Z",
  "description": "This connection to the north is ... broken, special, is it even really needed like this?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 195214,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.3,
      "looking_down_degrees": 54.7,
      "position": [
        5887.08,
        24.2,
        -107.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "85cd922a73356552b60d149eb3564f26",
  "rooms": [
    {
      "authored": {
        "centre": [
          394,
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
          394,
          -27,
          -2
        ]
      },
      "key": "mume:14849802",
      "map_id": "115621",
      "mmapper_cell": [
        398,
        -25,
        0
      ],
      "name": "Hunter's Guild"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:23:02.700Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 2.3°) from high above, tilted about 55° down, so it sees the ground and the north wall of the room. The viewed and current room is Hunter's Guild (map id 115621).

**What is drawn:**
- **Ground:** Grey-brown flagstone or cobble paving fills the middle and lower part of the view.
- **North (far, top centre):** A low wall of stacked tan-grey stone blocks runs across the view in two segments, left (about x 665–905) and right (about x 1005–1245). Between them is a gap of about 100 px showing green grass and no paving. There are no bushes in the gap.
- **West (left):** A tall beige building wall with a wooden-framed opening and wooden door/shutter pieces, plus a grey roof edge at the top left.
- **East (right):** A pale stone pillar and a tall pale wall run down the right edge, with grass beyond it.
- **Props:** A wooden crate or rack near the centre-right (about x 1120–1200, y 560–670).
- **Figures:** Several small dark shapes stand along the right side (around x 1230–1290), likely statues or figures, not confirmed.
- **Player:** A small figure with a cyan ring stands near the centre (about x 958, y 690).

**What looks wrong against the request:** The north exit ("path between two large bushes") is drawn as a bare gap in the stone wall, showing grass instead of a path. The bushes that should flank it are missing, as the room text notes. The request calls this connection broken and asks whether it is needed as built.

**Also seen:** A bright grey patch on the paving at the bottom centre may be a stray slab. The two wall segments are not joined to a visible path, so the north opening looks unfinished.

**Likely target:** Hunter's Guild (115621), about 85% sure. The missing north path between the two large bushes is the most probable piece. The wall gap is a guess, about 60% sure.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Trace the northern connection from 115621 and back through the wing towards 105225. Identify what the room descriptions require.
- Keep the legal route and check its continuity, rise and sightlines from each end.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1569.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Related evidence · 27 December 2026

FEAT.763 matched the floor elevations. Room 105227 connects the guild to 105225. Verify the opening and route before considering any change to the connection.

## Note 2026-12-27

The northern link is required. 115621 describes a path between two large bushes and 105227 climbs to the house. The floors meet. The bare opening still needs the two bushes. See storage/topics/feat-633/rivendell-finish-1227/northlink.md.

## Note 2026-12-27

Pushed integration/rivendell-routes-1227 @ 601dc5a9ff. The two junipers flank the shared opening 4 m farther east. Fixed the doorway snap and height guess. A second hillside pair 105212 and 105219 matches the same rule. 288 Python checks passed, two reviews passed after height correction. Godot and game checks after nb3.

## Independent review 2026-12-28 · 4278fb7b8aa0 · review_bays and review_bays_fresh

- reviewer: review_bays and review_bays_fresh
- model: Codex
- day: 2026-12-28
- sha: 4278fb7b8aa0
- verdict: land
- check: test_layout_py_placement.py
- remaining: Check 105227 north and both doorways in the next bake.
- source: storage/topics/rivendell-final-1228/ramp-review.md and ramp-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
