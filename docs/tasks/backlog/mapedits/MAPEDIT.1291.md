---
id: "MAPEDIT.1291"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "12 map-edit re-fixes: check and finish"
request_id: "bb884d6f1d4b2f02ad310742750d6bc7"
requested_at: "2026-11-28T01:08:17Z"
covered_by: "FIX.794"
landed: "d85ed13fc05e 2026-12-21"
review: {"reviewer": "indemma-reviewer subagent", "model": "opus", "day": "2026-12-27", "sha": "448a7147b0", "verdict": "land", "check": ["readable_size_smoke", "catacomb_entrance_smoke"], "source": "review subagent hand-back", "topic": {}, "recorded_by": "e01a0d35-53a7-47bd-8a75-b9555a131ccf"}
implementers: ["12 map-edit re-fixes: check and finish", "98eadd96-ad25-5797-8023-ee0843e66119", "Claude Sonnet (mapedit refix 1227)", "Tickets Verification", "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "mapedit refix 1227"]
stage: "handed-over"
branch: "claude/mapedit-refix-check-1227-326b7a"
worktree: "mapedit-refix-check-1227-326b7a"
assignment: {"session": "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "name": "12 map-edit re-fixes: check and finish", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-refix-check-1227-326b7a", "branch": "claude/mapedit-refix-check-1227-326b7a", "started": "2026-12-26T23:21:08Z"}
user_word: {"quote": "That foliage leading down - accepten on the spot, looks great", "day": "2026-12-27", "source": "the user in chat with session mapedit refix 1227, about the 13189 picture at f5fb731ccb", "recorded_by": "e01a0d35-53a7-47bd-8a75-b9555a131ccf"}
---

# MAPEDIT.1291 — we need to learn to place exit down and the ruin over each other. There should be dark opening in th

## Request and captured context

```json
{
  "context": {
    "current_room": "13189",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13189"
  },
  "created_at": "2026-11-28T01:08:17Z",
  "description": "we need to learn to place exit down and the ruin over each other. There should be dark opening in the hole of the ruin. And the down arrow shoud be pointing towards it. Also there is a door \"foliage\" involved",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 104824,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.2,
      "looking_down_degrees": 47.4,
      "position": [
        4882.67,
        23.15,
        2218.98
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "bb884d6f1d4b2f02ad310742750d6bc7",
  "rooms": [
    {
      "authored": {
        "centre": [
          331,
          -173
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
          331,
          -173,
          1.59307062625885
        ]
      },
      "key": "mume:11931014",
      "map_id": "13189",
      "mmapper_cell": [
        331,
        -173,
        0
      ],
      "name": "End of Animal Track"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:08:24.831Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 349°) from high above, tilted about 47° down, centred on the player's position in room 13189 "End of Animal Track". The player's cyan ring stands on the dirt track.

**What is drawn:**
- **Ground:** grey-green grass with scattered tufts, mostly in the foreground and left. A pale dirt track runs from the bottom centre up toward the ruin.
- **Ruin:** a mossy, stone shell at left-centre, roughly waist to head height. It has a dark recess or opening on its left side, facing the camera, and a lower broken wall section in front. It sits on the grass with no visible arrow or marker inside it.
- **Boulders:** clusters of brown rocks at the upper left and along the top edge of the ruin.
- **Water:** a dark teal lake fills the top and right of the frame, with a pale sandy shoreline.
- **Debris:** a dark wedge near the shoreline at the right, a broken plank-like piece and a crossed piece in the water at the right edge, and small dark shards in the grass at the lower left.
- **Labels:** none visible. No door is labelled.

**What looks wrong against the request:**
- The request asks for a down arrow pointing into the ruin's hole. No down arrow is visible anywhere in the picture.
- The request asks for a dark opening in the hole of the ruin. A dark opening exists on the ruin's left side, but it is not clearly the hole the down exit should lead into.
- The request mentions a "foliage" door. No door is visible; the nearest candidates are the grass tufts and shrubs around the ruin, which is a guess.

**Also seen:** the floating plank pieces in the water, the dark wedge at the shoreline, and the stray dark shards in the grass look like stray or unattached pieces.

**Likely target:** room 13189 "End of Animal Track" (map id 13189), since it is the viewed and current room. The ruin and its down exit are the likely subject. Confidence is moderate, because only this one room was captured and the arrow itself is absent from the picture.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Track: FEAT.272 (ways up and down, 2026-11-29)

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still no door

## Root cause (2026-12-02)

Covered by FIX.794.
Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1291.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the ruin stands over the way down, the hole is filled with the foliage door, but there is no down arrow pointing into it in any picture (13189-down, -close, -player)

Look at: room 13189, the down arrow at the ruin hole

Pictures:
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1291/13189-player.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1291/13189-play-north.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1291/13189-play-south.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1291/13189-down.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1291/13189-overview.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1291/13189-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked by the verification session on main 8cbc59f499. Right now: the ruin is over the exit down, the foliage door is there and the hole is dark. Still wrong: no down arrow points towards the opening.

## Note 2026-12-24

Branch mapedit/refix-c-1224 @0bc5fe5862. Cause (read from code, not rendered): the down arrow and the foliage door's name stand on one screen spot as the same word kind, so crowding hid the arrow. Now the arrow ranks after the name and lifts above it. Unchecked: nothing run or rendered (machine held for a bake), including the new case in tests/readable_size_smoke.gd. A picture must show a down arrow one line above '<> foliage', over the ruin's dark hole (13189).

## Independent review 2026-12-27 · 448a7147b0 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: opus
- day: 2026-12-27
- sha: 448a7147b0
- verdict: land
- check: readable_size_smoke, catacomb_entrance_smoke
- source: review subagent hand-back
- recorded_by: e01a0d35-53a7-47bd-8a75-b9555a131ccf

## Accepted by the user 2026-12-27

> That foliage leading down - accepten on the spot, looks great Said before the landing. Once claude/mapedit-refix-check-1227-326b7a is on main, close with tools/task_index.py close MAPEDIT.1291 and this quote.
