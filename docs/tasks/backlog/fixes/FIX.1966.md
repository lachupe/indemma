---
id: "FIX.1966"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1543"]
owner: "unassigned"
request_id: "ffd8dfdea0ce1dde1eac91bcb884b663"
requested_at: "2026-12-26T21:40:19Z"
verification: {"scenario": "The On the ground list names all a get all takes"}
topic_plan: "self"
fast_check: "loot_dialog_smoke"
deep_check: "landing gate"
implementers: ["Get all, chest place, Halls of Mandos name", "f2703e80-d10d-4b01-b61e-cb81c4bd91d0", "local_loot", "loot and room data"]
landed: "4d0372c54d7f 2026-12-27"
review: {"reviewer": "indemma-reviewer (fresh subagent)", "model": "opus", "day": "2026-12-27", "sha": "632b390be843", "verdict": "land", "check": ["loot_dialog_smoke"], "source": "review of the merge of main c7a5ea6b09, 12-27", "topic": {}, "recorded_by": "f2703e80-d10d-4b01-b61e-cb81c4bd91d0", "landed": "4d0372c54d7f 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1966 — clicked get all, while seeing just lantern, looted map too

## Request and captured context

```json
{
  "context": {
    "current_room": "123232",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123232"
  },
  "created_at": "2026-12-26T21:40:19Z",
  "description": "clicked get all, while seeing just lantern, looted map too",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 158662,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1232,
        15.79,
        222.65
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ffd8dfdea0ce1dde1eac91bcb884b663",
  "rooms": [
    {
      "authored": {
        "centre": [
          103,
          -49
        ],
        "frame": "space:cosy-inn",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-tower-hills",
        "position": [
          103,
          -48,
          0
        ]
      },
      "key": "mume:4831075",
      "map_id": "123232",
      "mmapper_cell": [
        103,
        -49,
        0
      ],
      "name": "Cosy Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:40:42.643Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands inside Cosy Room (map id 123232, the current and viewed room) and looks north (heading 0). It is raised about 15.8 units and tilted down about 46°, so the floor fills the lower half and the north wall rises behind the player figure.

**2. What is drawn:**
- **Floor:** grey-brown cobblestone, lit warmly in the centre and darker at the edges.
- **North wall (far):** whitewashed plaster with dark timber framing. A tall arched wooden door sits in the centre, with a lighter band above it.
- **Windows:** two tall framed windows flank the door on the north wall. The east side shows a wall with a curved stone or timber edge on the right.
- **Ceiling:** dark beams run across the top of the view.
- **Player figure:** a character stands at centre on the floor, with a teal ring under its feet.
- **Light source:** a small glowing point sits on the floor just beside the figure's feet, resembling a lantern.
- **Right edge:** a row of short white dashes runs along the east side, possibly wall trim or stray markers.
- **Not visible:** no bed, backpack, or book appears in the 3D view.

**3. What looks wrong:**
- The glowing lantern-like light on the floor beside the figure is still drawn, although the transcript shows "get all" picked up the lantern. Per the request ("get all, while seeing just lantern"), it should have been removed from the floor and not drawn in the room.
- Also seen: the room text says a lantern hangs from the rafters, but no hanging lantern is visible in the ceiling beams.
- Also seen: the white dashes on the east edge look like stray markers rather than wall parts.
- The request's "looted map too" does not match any 3D object here; the map is part of the client interface, not the room.

**4. Likely target:** Cosy Room, map id 123232. The stale floor lantern beside the player is the most likely piece the request concerns. Confidence is moderate, since the picture does not clearly show whether the light is a prop or a visual effect.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The "On the ground" loot list names everything a `get all` there takes: loose things, a carried container lying on the floor (backpack, sack, bag), and what lies on furniture (the book on the bed).
- Grab all's count matches the list; a row for a thing on furniture takes it from the furniture.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1543.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · 4997c0b4e4d4 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4997c0b4e4d4
- verdict: land
- check: loot_dialog_smoke
- source: subagent adb9582ba45e81021 final report, 2026-12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0

## Independent review 2026-12-27 · 4d0372c54d7f · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4d0372c54d7f
- verdict: land
- check: loot_dialog_smoke
- source: subagent adb9582ba45e81021 report at this SHA, 2026-12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0

## Independent review 2026-12-27 · 632b390be843 · indemma-reviewer (fresh subagent)

- reviewer: indemma-reviewer (fresh subagent)
- model: opus
- day: 2026-12-27
- sha: 632b390be843
- verdict: land
- check: loot_dialog_smoke
- source: review of the merge of main c7a5ea6b09, 12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
