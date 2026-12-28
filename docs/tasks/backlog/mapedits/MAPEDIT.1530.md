---
id: "MAPEDIT.1530"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "84306fb8a9c6492be73a883fc2f4f415"
requested_at: "2026-12-24T23:30:23Z"
follows: "MAPEDIT.1359"
verification: {"visual": "Secluded Valley takes nothing of the cell to its north and the way north still meets"}
topic_plan: "self"
fast_check: "place_by_hand check of hand_20261130_ridges"
deep_check: "user looks at 5926 after the bake"
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec"]
landed: "98c4fa56b748 2026-12-25"
landed_work: "98c4fa56b748"
review: {"reviewer": "verify-reviewer-1225", "model": "sonnet", "day": "2026-12-25", "sha": "98c4fa56b7", "verdict": "land", "remaining": "bake; pictures 5926, and 5925 from the south (MAPEDIT.1195)", "source": "<storage>/verify-queue/review-mapedit-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "98c4fa56b748 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1530 — This room may be of normal size, no need to take 0.5 room to the north

## Request and captured context

```json
{
  "context": {
    "current_room": "5926",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5926"
  },
  "created_at": "2026-12-24T23:30:23Z",
  "description": "This room may be of normal size, no need to take 0.5 room to the north",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 175624,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355.8,
      "looking_down_degrees": 45.6,
      "position": [
        5043.26,
        51.03,
        716.85
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "84306fb8a9c6492be73a883fc2f4f415",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -76.75
        ],
        "frame": "",
        "size": [
          1,
          1.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          341,
          -77,
          1.25934100151062
        ]
      },
      "key": "mume:12721337",
      "map_id": "5926",
      "mmapper_cell": [
        341,
        -77,
        0
      ],
      "name": "Secluded Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-24T23:30:35.170Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks almost straight north (heading about 356°) from a high position, tilted down about 46°. The viewed room is Secluded Valley (map id 5926), the current room. The player figure stands near the bottom-centre of the frame, roughly in this room.

2. **What is drawn:**
   - **Ground:** Mostly green-grey grass and moss in the centre and west. Pale grey-blue stony ground fills the upper-centre (north), and tan, sandy earth lies to the east and south-east.
   - **North:** A ring of boulders runs along the far north edge of the grassy area. Beyond it, the grey stone field continues to the top of the frame, where a brown cliff face rises at the top-right.
   - **West:** Dark, steep rocky slopes and scattered dark rocks sit at the left edge.
   - **East:** A row of large grey and tan boulders runs north–south along the right-centre.
   - **Props:** Lone spruce trees and a bramble tangle stand on the grass. A small brown post sits near the top-centre. A "CLIMB" label is drawn on the ground centre-left.
   - **Lines:** Pale dashed lines cross the ground as paths or edge markers, some running east–west and some north–south.

3. **What looks wrong against the request:** The request says the room is normal size and should not extend 0.5 room north. The grey stony area north of the boulder ring appears to continue past the room's north edge, which suggests the north extension is drawn (guess). The description also says the west side is a steep slope, but the picture shows dark rocks at the west edge rather than a clear steep slope.
   - **Also seen:** The north boundary of the room is hard to tell apart from the surrounding terrain. The "CLIMB" label and the brambles and spruces are placed on the ground, so they may be part of the room's contents.

4. **Likely target:** Secluded Valley (map id 5926), specifically its northern ground and stony field beyond the boulder ring. I am fairly sure of the room, since it is the only captured room and the view centres on it. I am less sure of the exact boundary, because the north edge is not clearly marked in the picture.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Secluded Valley 5926 is one normal cell (341,-77), size 1 x 1, and takes nothing of the cell to its north.
- On a Rocky Hilltop 5925 fills its own cell (341,-76), so the way 5926 north to 5925 still meets; the ways west, east, south and down of 5926 are unchanged.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1530.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-25 · 98c4fa56b7 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 98c4fa56b7
- verdict: land
- remaining: bake; pictures 5926, and 5925 from the south (MAPEDIT.1195)
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
