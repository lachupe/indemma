---
id: "FIX.1973"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1556"]
owner: "unassigned"
request_id: "916560af4ec1b298ccdd4e64bf9e8d66"
requested_at: "2026-12-26T22:11:31Z"
verification: {"test": "smoke test"}
topic_plan: "self"
fast_check: "rented smoke tests"
deep_check: "review and landing gate"
implementers: ["64208652-83f0-4452-8229-dd427c229837", "Person menu: nod, follow, friend marks, Thurn", "people-menu"]
landed: "b300e671edfb 2026-12-27"
review: {"reviewer": "Opus subagent reviewer", "model": "opus", "day": "2026-12-27", "sha": "b664df9a71", "verdict": "land", "check": ["thing_card_smoke", "friend_guard_smoke"], "source": "independent review 2026-12-27 of b664df9a71, report returned to the building session", "topic": {}, "recorded_by": "64208652-83f0-4452-8229-dd427c229837", "landed": "b300e671edfb 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1973 — Do this "mark as friend" and "do not anger" even work?

## Request and captured context

```json
{
  "context": {
    "current_room": "24",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "24"
  },
  "created_at": "2026-12-26T22:11:31Z",
  "description": "Do this \"mark as friend\" and \"do not anger\" even work?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 154346,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        131,
        0.25,
        100.97
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "916560af4ec1b298ccdd4e64bf9e8d66",
  "rooms": [
    {
      "authored": {
        "centre": [
          34,
          -40.5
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
          34,
          -41,
          -3
        ]
      },
      "key": "mume:15923562",
      "map_id": "24",
      "mmapper_cell": [
        32,
        -37,
        0
      ],
      "name": "Felak Uzbad Khuzdul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T22:11:38.235Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0), tilted about 46° down from a high position, over the floor of the Dwarven hall. The viewed room is 24, Felak Uzbad Khuzdul, which is also the current room.

**What is drawn:**
- **Ground:** Dark grey stone floor tiles across the whole view. A large brown-and-dark ornate carpet sits left of centre, mid-distance.
- **Walls and structures:** Pale stone pillars or columns at the top of the view, far north. Dark chairs or throne-like pieces stand at the right edge, east side.
- **Figures:** King Thorin II stands or sits centre-right, with a teal highlight ring, which marks him as the selected target. Dwarven captain, guide Thurin, and a cityguard are labelled nearby, west and south-west. A dwarf sergeant stands near the bottom.
- **Overlay panel:** A monster-mark dialog for King Thorin II. The "Mark as friend" button is greyed out (disabled). "Do not anger" and "Clear mark" look active. The Flags line shows "Glowing."

**What looks wrong against the request:**
- The **"Mark as friend"** button is greyed out, so it cannot be clicked. The request asks whether it works, and the picture shows that it does not respond.
- "Do not anger" appears enabled. Whether it works is not visible in the picture.

**Also seen:**
- The room's text lists armour along the walls and a throne of black rock as missing from the drawing. Only regal carpets are drawn.
- A minor overlay is present on the minimap, but no exit-arrow or geometry problem is clearly visible here.

**Likely target:** The request most likely points at the mark buttons in the King Thorin II dialog, in room 24, Felak Uzbad Khuzdul. I am fairly sure (about 80%) of this, because the greyed-out button is the only obvious defect in the frame. The room's missing decor is a less likely second target.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The card says in words that the figure is a friend or not to be angered (and whether by the player's own mark) and what that does, so a press of Mark as friend or Do not anger shows its effect.

## Validation

- tests/thing_card_smoke.gd: after Mark as friend the card says so in words.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1556.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · b664df9a71 · Opus subagent reviewer

- reviewer: Opus subagent reviewer
- model: opus
- day: 2026-12-27
- sha: b664df9a71
- verdict: land
- check: thing_card_smoke, friend_guard_smoke
- source: independent review 2026-12-27 of b664df9a71, report returned to the building session
- recorded_by: 64208652-83f0-4452-8229-dd427c229837

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
