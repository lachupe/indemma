---
id: "MAPEDIT.1654"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e9c52f936609c8cbf867e2f6f5c1938f"
requested_at: "2026-12-29T15:36:34Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Searching in a room with a sign no longer opens the Room Reader"}
topic_plan: "self"
fast_check: "wave4_text_core_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "73a9ec2636bc 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["wave4_text_core_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "73a9ec2636bc 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1654 — Alt+1 opened room reader?

## Request and captured context

```json
{
  "context": {
    "current_room": "123251",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123251"
  },
  "created_at": "2026-12-29T15:36:34Z",
  "description": "Alt+1 opened room reader?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 102930,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        -496,
        26.25,
        1256.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e9c52f936609c8cbf867e2f6f5c1938f",
  "rooms": [
    {
      "authored": {
        "centre": [
          -5,
          -112
        ],
        "frame": "space:valinor-4",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:valinor-4",
        "position": [
          -5,
          -112,
          0
        ]
      },
      "key": "mume:10578781",
      "map_id": "123251",
      "mmapper_cell": [
        -5,
        -112,
        0
      ],
      "name": "Halls of Mandos"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:36:41.490Z"
  }
}
```

## What the picture shows

**View:** The camera sits at about (-496, 26, 1257) in the display frame, looking north (heading 0) and tilted down about 46°, with a 40° field of view. It looks down into the Halls of Mandos (map id 123251), the current and viewed room. That room's listed position (-5, -112, 0) is far from the camera position, and the context gives no frame conversion, so I cannot confirm the camera is inside it.

**What is drawn:**
- **Centre, over the 3D view:** a large "Room Reader" window covering most of the screen. Its title bar has a "Write..." button (greyed), "Refresh", and a close "×" button with a "Close window" tooltip.
- **Window left column:** a header "Sign (sign)" and two list entries, both labelled "Sign". The first is highlighted in yellow-green.
- **Window right pane:** the heading "Sign", a sub-line "Sign", and the text "Are you sure you want to leave retirement? [yes/no]". Buttons Mono, Aa, Find and Copy sit above the text.
- **Bottom centre:** a small "bug report:" box containing the text "Alt+1 opened room reader?" with a clear "×".
- **Background 3D view:** a stone-floored room with tan walls, a beige block or ledge along the bottom and left, and a dark wall behind. The room is largely hidden by the window.
- **Right and bottom HUD:** a small minimap in the top right, the hotbar (Alt+2 to Alt+5 are labelled, Alt+1 is not), and the chat log with mapedit ticket lines and "You cannot do that here."

**What looks wrong against the request:**
- The request asks whether Alt+1 opened the room reader. The reader is open, so the answer is probably yes, but the hotbar does not label Alt+1 and the screen does not show which key was pressed.
- The reader shows a sign's text, not a room description, and the two list entries are both named "Sign", which looks like a duplicate.

**Also seen:** the chat log is full of unrelated mapedit ticket lines and "Pray" whispers; the 3D view is covered by the window.

**Likely target:** the Room Reader window, in the Halls of Mandos (123251). Confidence is high for the window and moderate for the Alt+1 answer.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Searching in a room with a sign no longer opens the Room Reader.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1654.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`wave4_text_core_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: wave4_text_core_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: wave4_text_core_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
