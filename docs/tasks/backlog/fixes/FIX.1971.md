---
id: "FIX.1971"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1550"]
owner: "unassigned"
request_id: "82102ab75229491f3fd95cd6ace5d1a5"
requested_at: "2026-12-26T21:53:11Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
implementers: ["log lines side session"]
landed: "fd3ba842f62c 2026-12-27"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "opus", "day": "2026-12-27", "sha": "6acf2a7343", "verdict": "land", "check": ["config_include_smoke"], "source": "reviewer's report to the builder session, 2026-12-27: verdicts carry over to this change once config_include_smoke passes, which the landing gate at 6acf2a7343 shows", "topic": {}, "recorded_by": "143f6183-800b-4681-aee6-b333f9882fff", "landed": "fd3ba842f62c 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1971 — no need to show (spell: bless) and (bless), i.e. twice, show just the latter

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
  "created_at": "2026-12-26T21:53:11Z",
  "description": "no need to show (spell: bless) and (bless), i.e. twice, show just the latter",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 112040,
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
  "request_id": "82102ab75229491f3fd95cd6ace5d1a5",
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
    "received_at": "2026-12-26T21:53:18.043Z"
  }
}
```

## What the picture shows

**View:** The camera sits high above the Tower Hills at about (1357, 21, 245) and looks north (heading 0) and down about 46°, with a 40° field of view. The viewed and current room is Brush-covered Valley (map id 123246). The player, Bimbarin, stands near the screen centre, where a cyan ring marks his position.

**What is drawn:**
- **Ground:** Olive-brown grass with a pale dirt trail running diagonally through the middle distance.
- **Far side (north):** A ridge of large grey-white and reddish-brown boulders with a dark tree line behind it.
- **Centre-left:** A dark rock cluster on the trail.
- **Right (east):** Reddish-brown and grey rocks, dark green trees toward the upper right, and Gandalf the Grey as a dark robed figure with a "Gandalf ·" label.
- **Near (south):** Low bushes and grass.
- **Overlays:** A minimap at top right with a yellow corridor, a chat log at bottom left, and a text box reading "map request (what is wrong here?)".

**What looks wrong against the request:** The request asks to drop the duplicate bless line and keep only the latter. In the chat log, the highlighted "(spell: bless)" line (about y 1052) still shows just above "Gandalf utters the word 'fido' (bless)" (about y 1071). The first line is the one to remove. The earlier "(spell: blindness)" lines follow the same pattern, but the request does not mention them.

**Also seen:** Nothing in the 3D view itself looks broken. No walls, doors or exits are visible, and the rocks and ground look intact.

**Which pieces it points at:** The request most likely concerns the chat-log lines, not the map. Confidence is moderate to high on the chat log. The only captured room is Brush-covered Valley (123246), and nothing in the view points to a map defect in it. Confidence that the room itself is the target is low.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A cast in the table shows one naming in the Log: "X utters the word 'fido' (bless)", with no "(spell: bless)" line before it.
- The player's config files lose, once, the shipped spell-word #print reading aids FEAT.587 moved into the game; other rules stay, and the file before is kept as .bak.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1550.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · 45bb257d6a · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: opus
- day: 2026-12-27
- sha: 45bb257d6a
- verdict: land
- check: config_include_smoke
- source: reviewer's report to the builder session, 2026-12-27, after 45bb257d6a
- recorded_by: 143f6183-800b-4681-aee6-b333f9882fff

## Independent review 2026-12-27 · 6acf2a7343 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: opus
- day: 2026-12-27
- sha: 6acf2a7343
- verdict: land
- check: config_include_smoke
- source: reviewer's report to the builder session, 2026-12-27: verdicts carry over to this change once config_include_smoke passes, which the landing gate at 6acf2a7343 shows
- recorded_by: 143f6183-800b-4681-aee6-b333f9882fff

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
