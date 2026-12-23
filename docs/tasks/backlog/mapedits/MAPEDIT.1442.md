---
id: "MAPEDIT.1442"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "mapedit-1442"
request_id: "708e9d5320401d7529e434a3d68bf8c8"
requested_at: "2026-12-11T11:46:24Z"
landed: "f5a8f9e5b6d1 2026-12-11"
implementers: ["d0febef2-ad85-448f-b364-626936b64c0c", "mapedit-1442"]
stage: "in-progress"
branch: "claude/mapedit-1442-5f521f"
worktree: "mapedit-1442-5f521f"
assignment: {"session": "d0febef2-ad85-448f-b364-626936b64c0c", "name": "mapedit-1442", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-1442-5f521f", "branch": "claude/mapedit-1442-5f521f", "started": "2026-12-23T18:47:14Z"}
---

# MAPEDIT.1442 — UX improve the info side of the chars. Most of the info above is already on the screen left. Just on

## Request and captured context

```json
{
  "context": {
    "current_room": "1",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1"
  },
  "created_at": "2026-12-11T11:46:24Z",
  "description": "UX improve the info side of the chars. Most of the info above is already on the screen left. Just on every selection request the char info automatically. Make the window wider and put all new space into the info bar to the right. Present the data well. More concise, i guess. No need to put all the text exactly as it is. It may be a bit more graphical and tabular at the same time",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 26128,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        32,
        7.59,
        44.1
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "708e9d5320401d7529e434a3d68bf8c8",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -3
        ]
      },
      "key": "mume:9982930",
      "map_id": "1",
      "mmapper_cell": [
        26,
        -35,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T11:46:31.121Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0), tilted about 46° down, at height 7.6 above the floor. The view is wide, with the floor filling most of the frame and a building wall at the far (north) edge. The viewed room is listed as map id 1, Kizdin Crafts, at display position (28, -37, -3). The camera sits near (32, 44), about 80 units south of that position, so the picture probably does not centre on room 1. This is a guess.

**What is drawn:**
- **Ground:** Large square grey-brown stone tiles with dark seams. Warm torchlight pools brighten the centre-left. Beyond the tiled area to the west (left of view) is a flat, pale grey-white surface with no tiles and a soft dark edge where it meets the floor.
- **North (far, top):** A pale stone building facade with pillars, two arched doorways, a dark recessed doorway with a bracket, and two wall-mounted torches with orange flames. A dark band runs along the top-left corner.
- **West (left, far):** A dark brown wall strip with a small dark bench or chest and a small grated plaque.
- **Centre-left:** A tall, stepped pale stone block (a broken staircase or ruined stair) rising toward the north wall. A small pale-green marker sits at its right edge, and a small dark round object lies at its base.
- **South (bottom, near):** A dark grey post or pillar, cut off by the frame bottom.
- **Figures:** None clearly visible.
- **Labels:** None.

**What looks wrong against the request:** The request concerns the character info panel: making the window wider, adding a graphical and tabular info bar, and auto-showing info on selection. The picture shows none of this. It contains no UI panel, no character info, and no selection highlight. Nothing in the 3D view matches the request's words.

**Also seen:**
- The stepped stone block appears to overlap or clip into the floor tiles, with no clear base.
- The pale flat area to the west has no floor tiles, with a hard edge at the tile border.
- The dark post at bottom-left looks cut off and unattached.

**Likely target:** The request most likely points at no room piece. If a room is involved, room 1 (Kizdin Crafts, map id 1) is the only captured one. My confidence is low, since the picture shows a different area from the request.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1442.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2235.json):

> I just figured - the screenshots are taken without the UI?? I wrote a ticket about the UI

## Session 2026-12-23

Built 12-11 (11e48cf444, b90ba95d7a: ask on selection, wider window with a fact table). The 12-17 'broken' says the pictures were taken without the UI. Since a4463354da (FIX.1264, 12-19: two windows at once) a left click opens only the small card and asks for no info, so 'on every selection request the char info automatically' is no longer met. Doubled, removed here: MUME's room line (the room card on the left already writes it) and 'holds X' when the equipment list is shown. Branch claude/mapedit-1442-5f521f @ e2467c3da2; examine_popup_smoke not run; needs a picture WITH the UI. Open question for the user: should a left click again fetch the info and show it in the big window in place of the small card (recommended, keepers keep their card), or in the small card?

## Answer 2026-12-23

Asked: 'Should a left click fetch the info and open the big details window again?' The user answered, verbatim: 'Keep small card'. So a left click stays as it is since a4463354da: the small card only, no big window, nothing sent. No code change for this. Not asked separately: whether the small card itself should fetch the info.
