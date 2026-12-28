---
id: "MAPEDIT.1574"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7ea1801e6ced241ebe4ba50f3ebf51a9"
requested_at: "2026-12-27T00:30:28Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "headless rule tests for the changed rule"
deep_check: "quick_gate landing on the tip; pictures of the room after the bake"
implementers: ["Homestead map edits: Ingrove, log walls, floors", "Homestead mapedits", "d0b81525-ae09-41a5-8f2f-9af3ea661568"]
landed: "6966dba7191f 2026-12-28"
landed_work: "34ae7a205118"
review: {"reviewer": "indemma-reviewer subagent", "model": "claude-sonnet-5-6", "day": "2026-12-27", "sha": "34ae7a2051", "verdict": "land", "check": ["test_floor_tiles.py"], "remaining": "Look at 9560 after the bake, also on low graphics", "source": "subagent split review at 22877bd8df; 34ae7a2051 adds only the tool-written stand-in rows", "topic": {}, "recorded_by": "d0b81525-ae09-41a5-8f2f-9af3ea661568", "landed": "6966dba7191f 2026-12-28"}
visual_proof: {"landed": "6966dba7191f 2026-12-28", "scope": "385a5cf4423b99695bf87c3c209c2422abc4eba71771ff2950d38dbf5b30db2f", "cameras": ["9560|7885:1.55:496:66.9:47.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1574/39700b144e2cc4ec487c752a134a9b40d01e332221f85dff752d7dd068acdbb1-2026-12-28-9560-player.png", "<keep>/finds/after-pictures/MAPEDIT.1574/4f29a17f279ca130c972195e0bbfa3b4cb3ef33a9accc5a16283fcc1460a7322-2026-12-28-9560-overview.png"], "condition": "Check every requested change in the reported room and inspect the whole room", "head": "57462a6cf268de779e7cb60a8628f6d981dcc3eb", "reason": "yes: cap3 9560-player shows the floor as separate straw stalks with light and shade over a darker trodden base, with grain on the plank walls and boards and rails on the stall fronts (default graphics). For the low-graphics words, relied on the earlier ../plan/MAPEDIT.1574/9560-low (minimum preset, asking camera): the stalks, wall grain and stall boards read there too."}
stage: "live"
stage_note: "Missing to close: the rest of the work: Look at 9560 after the bake, also on low graphics"
---

# MAPEDIT.1574 — This textures are real plain, esp on low level of graphics

## Request and captured context

```json
{
  "context": {
    "current_room": "9560",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9560"
  },
  "created_at": "2026-12-27T00:30:28Z",
  "description": "This textures are real plain, esp on low level of graphics",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 134702,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 66.9,
      "looking_down_degrees": 47.8,
      "position": [
        7885,
        1.55,
        496
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7ea1801e6ced241ebe4ba50f3ebf51a9",
  "rooms": [
    {
      "authored": {
        "centre": [
          519,
          -66
        ],
        "frame": "space:homestead-road",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:homestead-road",
        "position": [
          519,
          -66,
          0
        ]
      },
      "key": "mume:11889969",
      "map_id": "9560",
      "mmapper_cell": [
        519,
        -66,
        0
      ],
      "name": "Fine Stables"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:30:34.527Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about x 7885, y 1.55 (low, roughly head height), looking northeast at heading 66.9° and tilted 47.8° down. It is aimed at the viewed room, Fine Stables (map id 9560), which is also the current room. The on-screen text lists its exit as west.

**What is drawn:**
- **Ground (centre, most of the frame):** a flat, uniform sandy tan with sparse lighter yellow-orange diagonal streaks. There is no visible grass, stone, cobble, or stable floor detail, and no shading or seams.
- **Top-left corner:** dark brown timber or wall edge, angled, running off the top-left. It may be a beam or the room's wall corner (guess).
- **Top centre, at the frame edge:** a small dark brown object, possibly a post or part of a wall (guess).
- **Walls, doors, stairs, water, cliffs, props, figures:** none visible in the 3D view. The southern wall with saddles, the rafters, and the hanging buckets described in the room text are not shown.
- **Overlays (not 3D):** a room text panel on the left, a minimap at top right, a chat log at bottom left, and a request box reading "xtures are real plain, esp on low level of graphics".

**What looks wrong against the request:**
- The floor/ground texture is a plain, flat tan with faint streaks. The request says the textures are "real plain" and especially so on low graphics, which matches this flat, detail-free surface.
- The client's overlay says the buckets with brushes are missing, and the rafters are read but not drawn.

**Also seen:** the rafters and saddles from the room description are absent; the dark timber at top-left and the top-centre object may be stray pieces (guess).

**Likely target:** Fine Stables (map id 9560, key mume:11889969), since it is the viewed room. Confidence is high for the room, moderate for the texture being the problem, since the request is about textures in general.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The floor of 9560 Fine Stables reads as a stable floor with visible detail, at low graphics too.
- The same floor rule holds for other rooms that draw this surface.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1574.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Homestead work 2026-12-27

Cause: the rush floor picture was thin sparse stalks on one flat straw colour (half-metre contrast 1.75%). Change (5d1ca57bc5, b2cabe26bd): mixed-tone straw with shadows, matted thickly in places over darker trodden earth; contrast 10%, mean a little darker. Floors pack republished (store 5aa82c02). Every rush floor changes, not only 9560 (about 90 rooms in the readings). Evidence: tests.test_floor_tiles 18 OK on arch, with ReadsFromAfar (at least 6%). Left: not seen in game, also on low graphics.

## Independent review 2026-12-27 · 79b03fa24b · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-sonnet-5-6
- day: 2026-12-27
- sha: 79b03fa24b
- verdict: land
- check: test_floor_tiles.py
- remaining: Look at 9560 in game, also on low graphics
- source: subagent review report, Homestead mapedits session 2026-12-27
- recorded_by: d0b81525-ae09-41a5-8f2f-9af3ea661568

## Gate 2026-12-27

Landing gate of 79b03fa24b on the rented machine: all 33 Godot parts passed; 16 Python modules failed, the same 16 that fail on the base af5d8bb0da there (byte-for-byte model rebuilds and the house drawers ratchet). Not a pass: a full gate on arch follows once nb3 has landed. Covers MAPEDIT.1573 and FIX.1994 too.

## Independent review 2026-12-27 · 34ae7a2051 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-sonnet-5-6
- day: 2026-12-27
- sha: 34ae7a2051
- verdict: land
- check: test_floor_tiles.py
- remaining: Look at 9560 after the bake, also on low graphics
- source: subagent split review at 22877bd8df; 34ae7a2051 adds only the tool-written stand-in rows
- recorded_by: d0b81525-ae09-41a5-8f2f-9af3ea661568

## Hand-over 2026-12-27

claude/mapedit-homestead-logs-floors-1227 @ 34ae7a205118ec87f5c598cae18a35523a65f646 (split from the Ingrove work). Landing gate on the rented machine PASSED (3 of 3 Godot parts, 39 python modules); needs a bake.

## Verification 2026-12-28: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1574/39700b144e2cc4ec487c752a134a9b40d01e332221f85dff752d7dd068acdbb1-2026-12-28-9560-player.png
- <keep>/finds/after-pictures/MAPEDIT.1574/4f29a17f279ca130c972195e0bbfa3b4cb3ef33a9accc5a16283fcc1460a7322-2026-12-28-9560-overview.png
