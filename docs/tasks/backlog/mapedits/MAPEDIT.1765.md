---
id: "MAPEDIT.1765"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a330cca1cf123771d78209481f168511"
requested_at: "2026-12-29T16:16:19Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The character stands beside the well, not inside it"}
topic_plan: "self"
fast_check: "test of the standing place beside the well"
deep_check: "picture of the reported view"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "c7ff21cb67e8 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["arrival_off_wells_smoke"], "remaining": "the model itself: FIX.2351", "source": "storage/tmp/hardening/review-map.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "c7ff21cb67e8 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1765 — standing riiight in the very ugly model of the fountain

## Request and captured context

```json
{
  "context": {
    "current_room": "1669",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1669"
  },
  "created_at": "2026-12-29T16:16:19Z",
  "description": "standing riiight in the very ugly model of the fountain",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 152380,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        221.97,
        13.88,
        845.46
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a330cca1cf123771d78209481f168511",
  "rooms": [
    {
      "authored": {
        "centre": [
          40,
          -87
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          40,
          -87,
          0
        ]
      },
      "key": "mume:12235545",
      "map_id": "1669",
      "mmapper_cell": [
        40,
        -87,
        0
      ],
      "name": "Osse's Well"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T16:16:26.353Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0, north up) from above and in front, tilted about 46° down, with a 40° field of view. It is high above the ground, roughly over the southern part of the room. The viewed room is Osse's Well (map id 1669), the current room. The transcript confirms the player is in Osse's Well, which is a well, not a room with a fountain.

**2. What is drawn:**
- **Ground:** Large grey-beige flagstones with a faint leaf or pattern, covering the whole view.
- **North (far, top):** A pale white building wall with two tall arched windows, a pointed arch, and a pale pillar or buttress at the right edge. A dark grey wall runs along the top-right corner.
- **Centre:** The "fountain" is a cream-coloured octagonal stone base with a dark blue-grey top slab. A gold bar sits on the top slab. Below it is a teal basin holding water, with a dark central column or statue rising from the middle.
- **Props and figures:** An elf figure (labelled "Curifil", the elven guide) stands north-east of the well, marked with a blue dashed selection ring. A small pale object with a faint "me" label sits at the well's west side.
- **Tooltip:** A "Column" label is shown over the central column.
- **Bug report box:** The text "ding riiight in the very ugly model of the fountain" is typed into it.

**3. What looks wrong against the request:**
- The request asks the player to stand "riiight in" the fountain model. The well model is an octagonal stone well with a central column, and the player's position is not clearly inside the basin. Whether the player stands on the well or beside it is unclear from the picture.
- The model looks crude: the flat blocky top slab and the gold bar are simplistic.
- Also seen: the top slab seems to float above the base, and the basin looks like a flat textured plane.

**4. Likely pieces:** The request most likely points at the well model in Osse's Well (1669), specifically its central column and basin. Confidence is moderate (about 70%). The overall room identification is high confidence.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The character stands beside the well, not inside its model

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1765.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: arrival_off_wells_smoke
- remaining: the model itself: FIX.2351
- source: storage/tmp/hardening/review-map.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
