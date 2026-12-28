---
id: "MAPEDIT.1537"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "65b2966b690f353aaf3e74c949d4b2eb"
requested_at: "2026-12-25T00:43:24Z"
verification: {"visual": "Every requested change seen in the reported room, whole room looked at"}
topic_plan: "self"
fast_check: "tests/test_specs_apply.py"
deep_check: "capture of the room after a bake"
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec"]
landed: "07858c0fe330 2026-12-25"
landed_work: "07858c0fe330"
review: {"reviewer": "verify-reviewer-1225", "model": "sonnet", "day": "2026-12-25", "sha": "07858c0fe3", "verdict": "land", "remaining": "bake; picture from 1950", "source": "<storage>/verify-queue/review-mapedit-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "07858c0fe330 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1537 — This oak to the south is not correct, it should be an actual tree, with a platfor

## Request and captured context

```json
{
  "context": {
    "current_room": "1950",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1950"
  },
  "created_at": "2026-12-25T00:43:24Z",
  "description": "This oak to the south is not correct, it should be an actual tree, with a platfor",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 181206,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.9,
      "looking_down_degrees": 37.8,
      "position": [
        2897.85,
        34.37,
        709.69
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "65b2966b690f353aaf3e74c949d4b2eb",
  "rooms": [
    {
      "authored": {
        "centre": [
          207,
          -77
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          207,
          -77,
          1.41644024848938
        ]
      },
      "key": "mume:4954106",
      "map_id": "1950",
      "mmapper_cell": [
        207,
        -77,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-25T00:43:31.166Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of room 1950 (Old East Road, the current and viewed room) and looks north, heading about 357°. It is raised and tilted down about 38° with a 40° field of view, so the near ground fills the bottom of the frame.

**What is drawn:**
- **Foreground, south:** a large cut tree stump, close to the camera and centred. It has a flat, cracked, pale wood top with rings and a thick brown bark trunk with flared roots. It has no canopy, branches or platform.
- **Ground:** a grey-brown, cobbled or paved road runs east-west across the middle distance. Green grass lies on both sides, with a sandy patch to the east.
- **North (far):** boulder heaps on the rise, with grey rocks by the road and bushes growing close to it. A thin fence line runs along the west side.
- **West (left):** fences, dark conifers and a tall tree with a bare trunk.
- **East (right):** bushy trees and dark rubble rocks scattered over the road.
- **Labels:** none in the 3D view. The minimap at top right shows the surrounding map.

**What looks wrong against the request:** The oak to the south, the stump in the foreground centre, is a cut trunk with no living crown. The request asks for an actual tree with a platform, so this should be a standing tree with a canopy and a platform built into it. The request text is cut off at "platfor", so the exact platform detail is a guess.

**Also seen:** dark rubble stones lie scattered on the road and near the stump, and a few rocks appear to sit on the pavement edge. These may be intentional, but they look unsettled.

**Likely target:** The stump in the foreground south of room 1950 (Old East Road, map id 1950). I am fairly confident (about 80%), since it is the only tree in the near south and matches the request's "oak to the south". The room record gives only the Old East Road position, so whether the stump is a room prop or an overlay object is unknown.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- South of Old East Road (1950) stands a living oak with a crown and a platform in it, not a cut stump.
- Exits of 1950 and of the rooms at the oak lead to the same rooms as before.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1537.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-25 · 07858c0fe3 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 07858c0fe3
- verdict: land
- remaining: bake; picture from 1950
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
