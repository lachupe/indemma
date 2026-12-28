---
id: "MAPEDIT.1563"
kind: "mapedit"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "588bf9d2eb5944d4e7b38e43d4847679"
requested_at: "2026-12-27T00:06:45Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "focused test of the changed rule"
deep_check: "fresh review, and the stored camera view after the bake"
implementers: ["Grey Havens and Harlond map edits", "Havens mapedits", "dde89bf7-a5a8-4a42-b994-209da2021bfc"]
landed: "ed95a4c6c333 2026-12-28"
landed_work: "7adc4ced1552"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1563 — This room, rooms west, room south are all legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "1695",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1695"
  },
  "created_at": "2026-12-27T00:06:45Z",
  "description": "This room, rooms west, room south are all legendhome",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 211546,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.6,
      "looking_down_degrees": 65.6,
      "position": [
        256.98,
        36.74,
        896.32
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "588bf9d2eb5944d4e7b38e43d4847679",
  "rooms": [
    {
      "authored": {
        "centre": [
          42,
          -90
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          42,
          -90,
          0
        ]
      },
      "key": "mm:1695",
      "map_id": "1695",
      "mmapper_cell": [
        42,
        -90,
        0
      ],
      "name": "Vineyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:06:52.170Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost straight north (heading 356.6°), tilted about 65.6° down from a high position over the room. The player stands in the viewed room, Vineyard (#1695), which is the current room, at the centre of the frame.

**2. What is drawn (relative to the viewed room):**
- **Ground:** Grey-beige cobbled paving covers most of the room. Brown bare-earth patches sit on the west and south-west parts and in the south-east.
- **North:** A long white stone wall with pillars and a row of about six small shrubs in front of it. Beyond the wall is more paving.
- **East:** A column of twisted, vine-like hedge or rope runs the full east edge, with dense green bushes and trees beyond it.
- **West:** A tall blue-grey building wall and a dark slate roof fill the left side of the frame. A small wooden sign or post sits near the west edge.
- **South:** A low grey slate roof and a light wall edge along the bottom of the frame.
- **Figure:** A small brown character with a cyan selection ring stands at the centre.
- **Labels:** Floating letters "A", "D" and "S" are drawn on the ground, probably exit or direction markers.
- **Inset map:** The top-right mini-map shows the surrounding grid.

**3. What looks wrong against the request:**
- The request says this room, the west room and the south room are "all legendhome". The picture shows only the Vineyard. No west or south room is captured or labelled by name, so the claim cannot be checked against the picture.
- The room text describes a large fenced vineyard with grape vines, but the 3D shows paving and bare earth instead of vineyard soil. The grapes appear only as generic shrubs along the north wall.
- The room text says "Missing: fenced enclosure (no sides)". The fence is not drawn on any side, and the north side is a stone wall instead.
- Also seen: the brown earth patches look like unfinished ground, and the west and south edges are walls and roofs with no clear doorway.

**4. Likely target:** The viewed room, Vineyard (#1695), is the only captured room, and I am fairly sure it is the main subject. The west and south neighbours are probably the intended targets, but they are not in the context, so I cannot give their names or ids. The exit markers "A", "D" and "S" may relate to them (a guess).

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Room 1695, the rooms west of it along the map's exits and the room south of it are marked as legend homes the same way other legend homes are.
- Whatever a legend-home mark draws today is visible in those rooms; no other room changes.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1563.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Havens 2026-12-27

Change (branch claude/mapedit-havens-1227-118c91): 1695, 101436, 101438, 101437, 101439 and 119419 are the legend home space:the-vineyard-home, a door at 1694's west way, per the standing rule that deeper rooms are legend home too (tools/place_by_hand/havens_vineyard_home.json, layout_hand.json); the old Musical Garden stack is removed. Evidence: the spec's apply and check on the rented machine; the check's two lines are the expected 'do not meet' between 1694 and 1695. Left: not visible before a bake; look at 1694 after it.

## Pictures after the bake, 2026-12-28

The west way of 1694 is a wooden gate in the hedge to the legend home, the old garden stack is gone. A house wall stands close behind the gate. home1563, home1563o. arch storage/rented/results/main-1228-083721-3955778 (main deb2541994)

## Note 2026-12-28

Legend home at 1694 works in the pictures of main deb2541994, but a house wall stands close behind the gate. LEFT: the user's look, asked on 12-28, no answer yet. (note from the session 'Mapedit tickets from Cloudflare', which the user archives today; no session follows this up)

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
