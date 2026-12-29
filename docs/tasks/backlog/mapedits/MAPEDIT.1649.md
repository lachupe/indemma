---
id: "MAPEDIT.1649"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b1a637449148e24e940fdab124c5f10d"
requested_at: "2026-12-29T15:32:44Z"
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

# MAPEDIT.1649 — signs may showup as small tooltips in the game. This dialog may keep the history though!

## Request and captured context

```json
{
  "context": {
    "current_room": "18052",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18052"
  },
  "created_at": "2026-12-29T15:32:44Z",
  "description": "signs may showup as small tooltips in the game. This dialog may keep the history though!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 125200,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        -461,
        26.25,
        1256.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "b1a637449148e24e940fdab124c5f10d",
  "rooms": [
    {
      "authored": {
        "centre": [
          -3,
          -112
        ],
        "frame": "space:halls-of-awaiting",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:halls-of-awaiting",
        "position": [
          -3,
          -112,
          0
        ]
      },
      "key": "mume:4489332",
      "map_id": "18052",
      "mmapper_cell": [
        -3,
        -112,
        0
      ],
      "name": "Halls of Awaiting"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:32:51.506Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0) from above, tilted about 46° down, with a 40° field of view. The viewed and current room is Halls of Awaiting (map id 18052). The 3D view is mostly covered by the Room Reader dialog, so the room is only partly visible.

**What is drawn:**
- **Left of view, west:** a pale tan stone wall running diagonally, with a dark doorway or recess in it.
- **Top right, north-east:** a dark brick wall, with a small grey object on it near the top edge.
- **Centre and lower area:** a brownish stone or cobbled floor, with a dark flat object near the lower right.
- **Overlay, centre-left:** the Room Reader window, with two "Sign" entries in a list. The body reads "Are you sure you want to leave retirement? [yes/no]". Buttons are Write…, Refresh and close, plus Mono, Aa, Find and Copy.
- **Bug report box, lower centre:** a text field that reads "…e game. This dialog may keep the history though!"
- **Room text, top left:** "steward of the Valar · innkeeper", "large sign is posted upon the wall", "large bulletin board", "fine marble chessboard".
- **Chat log, lower left:** game output including "The voice of Rogon whispers to you 'No, U!'" (highlighted) and "The last ray of light fades…".
- **Hotbar:** Kill, Bash, Open, Close, Unlock, Lock and Flee buttons, plus a "Look sign" shortcut. An orange spinning ring sits over the log, probably a click effect, not scenery.

**What looks wrong against the request:**
- The request wants signs shown as small in-game tooltips. Instead, the sign opens in a full Room Reader window that covers much of the screen.
- The request says the dialog may keep history. Here the Sign entries are listed, but the body shows an unrelated retirement prompt, so the stored text is not the sign's content.

**Also seen:** the dialog window overlaps the 3D scene and the chat log. The "Write…" button looks greyed out.

**Likely target:** The request most likely points at the Room Reader dialog and the sign in Halls of Awaiting (18052). I am fairly sure of the room, since it is both current and viewed. I am less sure which sign entry (the two "Sign" items) the request means.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- What a sign says now appears on a small card next to the sign.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1649.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
