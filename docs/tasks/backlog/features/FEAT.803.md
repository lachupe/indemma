---
id: "FEAT.803"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1551"]
owner: "unassigned"
request_id: "4a1b4b625013c9805a0d76da505a45ec"
requested_at: "2026-12-26T21:54:36Z"
verification: {"test": "posture controls run stand, rest, sleep and wake"}
topic_plan: "self"
fast_check: "tests/posture_controls_smoke.gd"
deep_check: "none: HUD only"
implementers: ["bd34376f-9138-4d59-857f-67178cc28fe1", "riding and posture"]
landed: "50a23a454499 2026-12-27"
landed_work: "4f5011bc0bbc"
review: {"reviewer": "Opus subagent (indemma-reviewer)", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "4f5011bc0bbc", "verdict": "land", "check": ["posture_controls_smoke"], "source": "subagent report, riding and posture session, 2026-12-27: LAND holds at 4f5011bc0b", "topic": {}, "recorded_by": "bd34376f-9138-4d59-857f-67178cc28fe1", "landed": "50a23a454499 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.803 — Mmm, we need controlls for stand, rest, sleep

## Request and captured context

```json
{
  "context": {
    "current_room": "123246",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123246"
  },
  "created_at": "2026-12-26T21:54:36Z",
  "description": "Mmm, we need controlls for stand, rest, sleep",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 121224,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1357,
        21.39,
        245.28
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4a1b4b625013c9805a0d76da505a45ec",
  "rooms": [
    {
      "authored": {
        "centre": [
          111,
          -49
        ],
        "frame": "space:the-tower-hills",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-tower-hills",
        "position": [
          111,
          -49,
          0
        ]
      },
      "key": "mume:3335888",
      "map_id": "123246",
      "mmapper_cell": [
        111,
        -49,
        0
      ],
      "name": "Brush-covered Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:54:42.993Z"
  }
}
```

## What the picture shows

**View**
The camera looks north (heading 0, north up on the map) from high above the room, tilted about 46° down, so the ground is seen at a steep angle. The viewed room is 123246, Brush-covered Valley, which is also the current room. Its exits are south and west.

**What is drawn**
- **Ground:** A tan-brown dirt trail runs from the bottom centre up toward the middle of the view. Green grass fills the sides, more so on the right and in the lower corners.
- **Rocks:** Grey and reddish-brown boulders form a band across the upper half and along both edges. A large grey boulder sits right of centre, and a dark rock cluster sits left of centre.
- **Trees:** Dark green trees fill the upper right.
- **Figures and labels:** A horse of the Rohirrim with the labels "Horse of the Rohirrim" and "Gandalf" sits low, right of centre. A teal selection ring marks the player's position near the centre. A small dark stone pile lies just above it.
- **Interface:** The bottom action bar shows Kill, Open, Close, Unlock and Lock, with F3, F4, F9 to F12 slots empty. The status reads "standing". There are no stand, rest or sleep controls.

**What looks wrong against the request**
The request asks for stand, rest and sleep controls. The action bar has none of them, so the missing controls are in the interface, not on the map. The room geometry shows nothing clearly broken against the room's description.

Also seen: nothing obviously broken in the terrain. The overhead minimap at top right shows the trail as a plain line.

**Likely target**
- The request most likely points at the bottom action bar (the F-key row and the buttons beside it), where the stand, rest and sleep controls should be. Confidence is moderate.
- The room it concerns is 123246, Brush-covered Valley, with high confidence, since it is the only captured room.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The state word under the player's portrait is a button. Clicked (either mouse button) while not riding it opens a menu: Stand, Rest, Sleep; while asleep: Wake.
- Each entry runs the plain command (`stand`, `rest`, `sleep`, `wake`) through the client's command runner, the one a key can be bound to. No key is shipped bound.
- Design choice (2026-12-26, session): the control is the state word, not the action bar (the player's slots) and not three new buttons (the hero frame's row is full of effects).

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1551.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

- tests/posture_controls_smoke.gd: the state word's button, its menu and the command each entry runs.

## Independent review 2026-12-27 · 4f5011bc0bbc · Opus subagent (indemma-reviewer)

- reviewer: Opus subagent (indemma-reviewer)
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4f5011bc0bbc
- verdict: land
- check: posture_controls_smoke
- source: subagent report, riding and posture session, 2026-12-27: LAND holds at 4f5011bc0b
- recorded_by: bd34376f-9138-4d59-857f-67178cc28fe1

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
