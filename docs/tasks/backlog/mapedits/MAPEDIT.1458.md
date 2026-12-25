---
id: "MAPEDIT.1458"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de023230bdde834165d6e9763aeff632"
requested_at: "2026-12-16T22:13:44Z"
verification: {"visual": "Room 120512 has no unwanted horse prop and no repeated identical cone clutter"}
topic_plan: "self"
fast_check: "unit/smoke tests for prop/clutter selection rule"
deep_check: "visual capture of room 120512 after bake"
landed: "95d3cceb36e1 2026-12-20"
implementers: ["agy-ca702afd"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_props_bake.py"], "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "95d3cceb36e1 2026-12-20", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 95d3cceb36e1 fad2001cfdc373e6 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1458 — Please, get rid of this horse. And check where the cones come from. Why so many, why exactly the sam

## Request and captured context

```json
{
  "context": {
    "current_room": "120512",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120512"
  },
  "created_at": "2026-12-16T22:13:44Z",
  "description": "Please, get rid of this horse. And check where the cones come from. Why so many, why exactly the same ones",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 185538,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 123.7,
      "looking_down_degrees": 1.5,
      "position": [
        2960.72,
        16.03,
        1235
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "de023230bdde834165d6e9763aeff632",
  "rooms": [
    {
      "authored": {
        "centre": [
          211,
          -112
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
          211,
          -112,
          3.1275475025177
        ]
      },
      "key": "mume:3604357",
      "map_id": "120512",
      "mmapper_cell": [
        211,
        -112,
        0
      ],
      "name": "Greenway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-16T22:13:51.192Z"
  }
}
```

## What the picture shows

**View:** The camera looks southeast (heading 123.7°, between east and south), level with the ground (1.5° down), at about 16 units height. It is 1.5 to 1.7 km away from the viewed room. The camera position (2960, 1235) does not match Greenway's position (211, -112), so the camera is not standing in the room. The viewed room is Greenway (120512), as the context says.

**What is drawn:**
- **Ground:** Olive-brown grass across the whole foreground, with dense tufts of spiky green and yellow-green blades. Shallow, reflective grey-blue water pools lie in the right foreground and as thin strips on the left.
- **Centre-left:** A wooden fence or pen section, pale brown, with a large octagonal wooden ring or wheel set into it.
- **Figure:** A dark brown, low-poly horse stands beside the fence, facing left, with its head up.
- **Midground and right:** Many identical grey, cone-shaped rock or pile props in a long row, all the same shape and size.
- **Background:** Pine and broadleaf trees, a brown dome-shaped hill, a curved dark pole or horn shape above the horizon, snow-capped peaks on the far left, and green rolling hills on the far right. Clear blue sky with no clouds.

**What looks wrong against the request:**
- The request asks to remove the horse; the dark horse model beside the fence is the object to delete.
- The grey cones in the midground repeat with identical shape and spacing, which matches the request's "why so many, why exactly the same". They look like one prop copied many times, not varied terrain.

**Also seen:**
- The octagonal wooden ring overlaps the fence and sits partly in the grass.
- The curved dark pole above the horizon floats with no visible base.

**Likely target:** Greenway, map id 120512. Confidence is moderate: the context names it as the viewed room, but the camera is far from its coordinates, so the cones may come from a neighbouring piece I cannot identify from the picture.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Room 120512 no longer shows the unwanted horse prop, and the repeated identical cone/tree clutter source is fixed at its root cause.
- Capture rooms: 120512

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1458.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

Cones in this picture: FIX.1204 (the horse is this map edit).

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the place of the asks: the fix (95d3cceb36) keeps the wrecked wagon as a cart without its horse, yet no cart is in any picture, so where the horse stood is not shown; 120512-player looks north along the road at a row of large standing rocks, and the cones were the shrubs of the brush rooms beside the road (FIX.1204: 120789, 120788, 120845), which no picture shows at eye height; 120512-overview is too high to tell a horse or shrub kinds
Missing view: room 120512 at eye height looking east toward the cart (the place of the old horse) and the brush field beside it (rooms 120789, 120788, 120845), daylight
Capture plan: d1a5060f43a781cf0ecf9a8c5fd66cb234d7919003546d0ed5b23659424cc1af

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_props_bake.py
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
