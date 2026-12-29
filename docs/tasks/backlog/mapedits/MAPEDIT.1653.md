---
id: "MAPEDIT.1653"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "74d79b8cf3fb348354af0f8bedc2f327"
requested_at: "2026-12-29T15:36:14Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "A quick button whose number key you bound yourself now says so in its hint"}
topic_plan: "self"
fast_check: "quick_buttons_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "55c7a7bba768 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["quick_buttons_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "55c7a7bba768 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1653 — first quick action has no hotkey?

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
  "created_at": "2026-12-29T15:36:14Z",
  "description": "first quick action has no hotkey?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 117716,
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
  "request_id": "74d79b8cf3fb348354af0f8bedc2f327",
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
    "received_at": "2026-12-29T15:36:20.767Z"
  }
}
```

## What the picture shows

**1. View:** The camera is above and south of the room, looking north (heading 0) and tilted down about 46°, at a fairly high angle. The player, Agronom, stands near the centre of the room, and the viewed room is Halls of Mandos (map id 123251), which is also the current room.

**2. What is drawn:**
- **Ground:** A large square floor of dark grey-brown stone tiles.
- **Walls:** Pale sandstone walls on the north, east and west sides, with a darker cap and a corner pillar at each corner. The north wall is full height. The south edge, nearest the camera, shows no clear wall, only a low ledge.
- **Doors and openings:** None are drawn, and no exit arrows appear. The text panel says "No mapped exits".
- **Props:** A dark chest or throne sits against the north wall, with an orange selection ring. A cyan ring marks the player's position near the centre.
- **Floor items:** A hunting knife, a torch and a pair of slate-blue pants lie on the floor near the player, labelled in the 3D view.
- **Overlay:** A "bug report" dialog box sits over the lower-middle of the room, containing the request text.

**3. What looks wrong against the request:**
- In the quick-action strip above the bottom buttons, "Pray Fornost" (around x 665, y 1026) is the first entry and shows no Alt-key hotkey label. The other entries show "Alt+2", "Alt+3", "Alt+4" and "Alt+5". The request's first quick action most likely means this item, which should show an Alt+1 label.
- Also seen: the bottom action bar (Kill F1 through Flee keypad 0) shows hotkeys, so the problem is limited to the top strip.
- Also seen: the room's south edge looks unwalled, which may be intended but is not confirmed.

**4. Likely pieces:** The request points at the Halls of Mandos room (map id 123251) only as the place the screenshot was taken. The quick-action strip is a client UI element, not map geometry, so the map itself probably has no matching fault. I am fairly sure about the missing label on "Pray Fornost" (high confidence) and unsure whether the map needs any change at all (low confidence).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A quick button whose number key you bound yourself now says so in its hint.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1653.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`quick_buttons_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: quick_buttons_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: quick_buttons_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
