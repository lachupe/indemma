---
id: "MAPEDIT.1583"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "98a47664a544c63b1b9127335441bb01"
requested_at: "2026-12-28T16:57:17Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "the user's view, before and after, shows the acceptance"}
topic_plan: "self"
fast_check: "map-edit checks"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "239e1651b42d", "verdict": "land", "check": ["painted_hall_outside_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-142.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# MAPEDIT.1583 — Thats a silly view. is it really open?

## Request and captured context

```json
{
  "context": {
    "current_room": "84",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "84"
  },
  "created_at": "2026-12-28T16:57:17Z",
  "description": "Thats a silly view. is it really open?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 163632,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 272.1,
      "looking_down_degrees": -8.8,
      "position": [
        77,
        1.14,
        192
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "98a47664a544c63b1b9127335441bb01",
  "rooms": [
    {
      "authored": {
        "centre": [
          31,
          -47
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          31,
          -47,
          0
        ]
      },
      "key": "mume:12080617",
      "map_id": "84",
      "mmapper_cell": [
        29,
        -47,
        0
      ],
      "name": "A Big Pond"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T16:57:23.776Z"
  }
}
```

## What the picture shows

A Big Pond (84). Blue sky and trees stand above a road with carp on it. Ahead the end of a blue painted vault is exposed as a rectangular slab. Check the pond surface, the exposure of this stretch and the edge of the painted hall together.

_Read at intake on 2026-12-28 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Seen from 84 looking west, the painted hall ends in a finished outside face with its opening; no bare vault slab, no sky painting outside. The park stays open to the sky.
- The pond at 84 shows water under the carp.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1583.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Blue Mountains assessment

Room 84 is SHALLOW with water, a boat flag and two canoes. Room 17652 west is a promontory overlooking the plains. Preserve the open park and pond. Looking west at 272.1 degrees, check the pond surface beneath the carp and give the painted vault a finished outside face where room 81 meets the park. Keep the sky painting inside.

## Decisions and evidence

28 Dec, the user on the sheet of 1583-1585: "On the screenshot we can still see the hall opening to the right" (read as: right of the right pier, under the painted ceiling, seen from 84). The hall front waits for an answer of the Blue Mountains session 01a2ba4d (who builds it; clash in dwarven_hall.gd with feat/dwarf-inlay-1228 and feat/dwarf-memorial-1228).

## Decisions and evidence

28 Dec, agreed with the Blue Mountains session (board e03fa375419b): Bugfixing builds the front of 81 and closes its outside, in a file of its own; none of their branches does.

## Independent review 2026-12-29 · fd609963228f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: fd609963228f
- verdict: hold
- check: painted_hall_outside_smoke
- source: storage/topics/bugfixing-1224b/review-independent-140.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-29 · 239e1651b42d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 239e1651b42d
- verdict: land
- check: painted_hall_outside_smoke
- source: storage/topics/bugfixing-1224b/review-independent-142.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
