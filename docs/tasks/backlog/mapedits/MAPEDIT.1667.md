---
id: "MAPEDIT.1667"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "80dfd4210e35c6c6e309093f537a2b39"
requested_at: "2026-12-28T17:22:21Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Who and Where now refresh by themselves while open, and their Tell and Whois controls are lighter"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "17afa50eb89d 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["wave4_dialogs_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "17afa50eb89d 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1667 — refresh button is huge. Do we even need it, we could just refresh every X seconds? The tell and whoi

## Request and captured context

```json
{
  "context": {
    "current_room": "69",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "69"
  },
  "created_at": "2026-12-28T17:22:21Z",
  "description": "refresh button is huge. Do we even need it, we could just refresh every X seconds? The tell and whois buttons are also ugly",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 131368,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 306.6,
      "looking_down_degrees": 8.7,
      "position": [
        29,
        -8.06,
        24
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "80dfd4210e35c6c6e309093f537a2b39",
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
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -2
        ]
      },
      "key": "mume:5880434",
      "map_id": "69",
      "mmapper_cell": [
        25,
        -36,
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
    "received_at": "2026-12-28T17:22:27.969Z"
  }
}
```

## What the picture shows

**View**

The camera stands in the dwarven halls, looking northwest (heading about 307°, a little north of west) and tilted down about 9°. Its field of view is 72°. The viewed and current room is Kizdin Crafts (map id 69). The captured room lies almost due north of the camera, so it sits about 50° right of the view centre, near the edge of the frame.

**What is drawn**

- **3D scene:** A large grey-tan stone wall fills the centre. A dark arch frames the upper left, and a stone pillar or door frame with small glowing gem-like ornaments stands on the right. The floor is grey-brown flagstone, with a low step at the lower right.
- **Field Intel panel (centre):** A dark UI window with tabs (Who, Where, Whois, and so on). Below the tabs is a large square **Refresh** button at the left of a text block ("16 allies on. 119 players engaged..."). Player rows (Gridófin, Skordo, Woden, Bimbadur, Curve) each show small pill-shaped **Tell** and **Whois** buttons, which are dark with light text.
- **Bug report box:** A small input field overlaps the panel's upper right, reading "seconds? The tell and whois buttons are also ugly".
- **Minimap (top right)** and a chat log (lower left) are also visible.

**What looks wrong against the request**

- **Refresh button:** It is the oversized square tile at the left of the Who tab's header, about 65 × 55 px, far larger than the text beside it. The request says it is huge and asks whether a timed refresh would replace it.
- **Tell and Whois buttons:** They are the small pills beside Gridófin and Curve. The request calls them ugly, so they need a visual redesign.
- **Also seen:** The bug report input overlaps the Field Intel panel's upper edge, and the panel's list is cut off at the scrollbar. The 3D scene is unrelated to the request.

**Likely target**

The request points at the Field Intel panel, not the map. I am confident about the Refresh and Tell/Whois elements. Map room 69 (Kizdin Crafts) is only the viewed room, and nothing in the request concerns its walls or exits.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Who and Where now refresh by themselves while open, and their Tell and Whois controls are lighter.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1667.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`wave4_dialogs_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: wave4_dialogs_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: wave4_dialogs_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
