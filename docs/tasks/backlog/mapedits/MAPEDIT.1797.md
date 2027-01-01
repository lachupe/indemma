---
id: "MAPEDIT.1797"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b772075709a7ac405f928b940700807d"
requested_at: "2026-12-30T00:26:24Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Cast breath of briskness: it can be heard", "visual": "Seen in the game: it can be heard"}
topic_plan: "self"
fast_check: "spell_sounds_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "b83478e73953 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["spell_sounds_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "b83478e73953 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1797 — breath of briskness went without a sound

## Request and captured context

```json
{
  "context": {
    "current_room": "117078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117078"
  },
  "created_at": "2026-12-30T00:26:24Z",
  "description": "breath of briskness went without a sound",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 177496,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 84,
      "looking_down_degrees": 38.4,
      "position": [
        3465.89,
        20.32,
        1202.33
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "b772075709a7ac405f928b940700807d",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -110
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -110,
          0.434782594442368
        ]
      },
      "key": "mume:15496063",
      "map_id": "117078",
      "mmapper_cell": [
        244,
        -110,
        0
      ],
      "name": "Sign of the Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:26:31.128Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands at ground-level height, raised above the street, and looks almost due east (heading 84°) and tilted down about 38°. The viewed room is the Sign of the Prancing Pony Inn (map id 117078), which is also the current room. The room is in Bree.

**2. What is drawn:**
- **Ground:** Grey cobblestone paving covers the whole open area, with darker shadowed patches near the centre and foreground.
- **Centre-right (east, near-far):** A large round grey stone fountain with blue water and a raised rim. Its label is "large fountain made from grey stone, pours water from its centre". An orange arc sits on its right edge.
- **Figures:** "Iodvin the Beorning" stands beside the fountain, with a blue selection ring under him. A "Pack horse" stands in the foreground centre, with a blue ring under its front. The horse's body is partly cut off at the bottom.
- **Left (north side of the view):** A timber-framed building with dark beams and pale plaster. A hanging sign with a white horse emblem hangs from its wall.
- **Right (south side of the view):** A tall grey stone building with dark window frames. A dark doorway or recess is visible on its lower part.
- **Far end:** Buildings and street continue into the distance under a dark night sky.
- **Overlay:** Orange glowing markers appear near the fountain and at the far right edge, probably exit or interaction markers. The minimap (top right) shows the inn's position in the Bree street network.

**3. What looks wrong against the request:** The request says "breath of briskness went without a sound", which is a sound or message issue. Nothing in the picture shows audio, a sound message, or a missing sound. The visible geometry looks intact. The bug-report text box shows the same request text.

**Also seen:** The orange markers near the fountain and at the right edge could be stray overlay arrows; they are unexplained. The horse and Iodvin rings are selection highlights, not scene geometry.

**4. Likely target:** The Sign of the Prancing Pony Inn (117078, key mume:15496063) is the most likely room. This is a guess: the picture shows the room but not any sound. The Pack horse and Iodvin are the two mobiles present, so one of them may be the source of the "breath of briskness" message. I am not sure which.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Cast breath of briskness: it can be heard.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1797.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 1ada1afa6cc2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 1ada1afa6cc2
- verdict: land
- check: spell_sounds_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: spell_sounds_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
