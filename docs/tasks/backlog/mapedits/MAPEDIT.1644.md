---
id: "MAPEDIT.1644"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "07b6ba744e22653d2816bd1a2a3ed2ba"
requested_at: "2026-12-29T14:51:41Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "What a sign says now appears on a small card next to the sign"}
topic_plan: "self"
fast_check: "thing_card_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "eec97710e662 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["thing_card_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "eec97710e662 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1644 — examine and read show nothing of the sign. Could be some sort of tooltip at least

## Request and captured context

```json
{
  "context": {
    "current_room": "117091",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117091"
  },
  "created_at": "2026-12-29T14:51:41Z",
  "description": "examine and read show nothing of the sign. Could be some sort of tooltip at least",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 183310,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 48.1,
      "position": [
        3444,
        35.04,
        1245.35
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "07b6ba744e22653d2816bd1a2a3ed2ba",
  "rooms": [
    {
      "authored": {
        "centre": [
          241.25,
          -111
        ],
        "frame": "space:bree",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          241,
          -111,
          0.347826093435287
        ]
      },
      "key": "mume:6790524",
      "map_id": "117091",
      "mmapper_cell": [
        241,
        -111,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T14:51:47.723Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0) from above the street, tilted about 48° down, with a 40° field of view. It stands roughly 35 units up. The player Idwar stands in the Old East Road (map id 117091), which is both the current and the viewed room. The sign is on this road.

**What is drawn:**
- **Ground:** A dark grey cobblestone road runs north-south down the centre. A raised stone kerb or path runs alongside it.
- **Left (west):** Timber-framed buildings with lit orange windows, rising high.
- **Right (east):** A tall wall or fence runs along the road, with a dark timber-framed building beyond it.
- **Upper area (north):** Further timber-framed buildings and a lit window. The minimap in the top right shows labelled rooms (Lodging Foyer, The Prancing Pony Lounge, Brightwith Gallery), but those are not captured rooms and are not part of this request.
- **Figures and props:** Idwar stands near the bottom centre with a lantern glow. A dark figure stands farther up the road, and small white lights float near the buildings.
- **Sign:** The wooden direction sign is near the player, inside an orange selection ring. A tooltip box sits to the right with the title "Wooden direction sign", the line "A wooden direction sign is here.", and two buttons, Examine and Read.
- **UI:** A bug report input box at the bottom contains the typed text.

**What looks wrong against the request:**
- The tooltip on the sign (right of the player, around the centre-right of the picture) shows only the one-line room description and the Examine and Read buttons. The request says these produce nothing about the sign. The sign's full text, such as "The sign has various wooden boards pointing in different directions...", appears only in the chat log at the bottom left, not in the 3D view. The tooltip should show that text.

**Also seen:**
- The chat log is the only place the examine and read output appears.
- Some dark, grey-blue slabs and shadows near the lower right road edge look like unlit geometry (guess).

**Likely target:** Room 117091, Old East Road (key mume:6790524). I am confident about this, since the sign and tooltip are in this room. The fault is most likely in the tooltip or examine/read display for the wooden direction sign object, not in the room geometry.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- What a sign says now appears on a small card next to the sign.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1644.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`thing_card_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: thing_card_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: thing_card_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
