---
id: "MAPEDIT.1782"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "80c415704729495858cc2e7593cf0634"
requested_at: "2026-12-30T00:05:53Z"
reporter: "86c4c606"
verification: {"visual": "Check the reported room after the next bake"}
topic_plan: "self"
fast_check: "python test of the rule or hand rows"
deep_check: "look at the baked room"
track: "House kit track"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40"]
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# MAPEDIT.1782 — grey havens is still in some hole, it has to be higher, it has to be on par with this bridge. both r

## Request and captured context

```json
{
  "context": {
    "current_room": "257",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "257"
  },
  "created_at": "2026-12-30T00:05:53Z",
  "description": "grey havens is still in some hole, it has to be higher, it has to be on par with this bridge. both rooms",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 96250,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 127.9,
      "looking_down_degrees": -3.2,
      "position": [
        550.03,
        3.21,
        625.67
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "80c415704729495858cc2e7593cf0634",
  "rooms": [
    {
      "authored": {
        "centre": [
          63,
          -76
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
          63,
          -76,
          1.13621735572815
        ]
      },
      "key": "mume:14772747",
      "map_id": "257",
      "mmapper_cell": [
        63,
        -76,
        0
      ],
      "name": "Bridge before the Grey Havens"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:05:59.243Z"
  }
}
```

## What the picture shows

**View:** The camera stands low (height about 3.2) and looks southeast (heading 127.9°, between east and south), tilted slightly down (-3.2°). The viewed and current room is 257, "Bridge before the Grey Havens". The player, Agronom, stands on the bridge in the centre of the frame.

**What is drawn:**
- **Centre:** a wooden bridge with a dark plank deck and a low railing on both sides. Its deck sits well above the surrounding ground. Stone or wooden supports hang below it, and it extends left and right out of frame.
- **Yellow letters:** an "A" on the left rail and an "S" on the right rail. They look like floating labels, not props.
- **Left, near:** a tall dark cypress-like spire rising from the ground.
- **Behind the bridge:** dark tree masses and a small building or wall silhouette.
- **Right, far:** a stone-walled building with a grey roof. A floating label reads "The Grey Havens". It appears to sit lower than the bridge deck, at the level of the land beside the water, not raised to match it.
- **Background:** dark hills and snow-capped peaks, a night sky with stars.
- **Foreground and lower area:** dark water and grass along the bottom.

**What looks wrong against the request:** The request says the Grey Havens must be raised to the bridge's height. In the picture, the Grey Havens building and its ground sit noticeably lower than the bridge deck, so the height difference the request describes is visible. The Grey Havens room itself is not in the captured context (only room 257 is), so its exact position cannot be checked here.

**Also seen:** The "A" and "S" letters on the rails are floating labels, not part of the bridge. The minimap shows the Grey Havens label sitting in a low area near the bridge.

**Likely target:** Room 257 "Bridge before the Grey Havens" (id 257) is the captured room. I am fairly sure it is the bridge the request means. The second room, "The Grey Havens", is named in the picture but has no id in the context, so I cannot name its map id.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The outside rooms of the Grey Havens city model and its gate stand level with the deck of bridge 257 ("it has to be on par with this bridge. both rooms").
- Their exits stay walkable and no water is lifted.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1782.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-30

Goes into the bake after Bake 2 (package wide1230 was frozen before this report).

## Note 2026-12-30

The user, 2026-12-30: "Tickets and send to corresponding sessions". Goes to the House kit track (Grey Havens). Fix written by Hardening, not reviewed, needs a bake: commit 71f9b3cc02 on origin/mapedit/reports-map-1230. Rooms, heights, tests and the views to look at after the bake: storage/tmp/hardening/swarm/map-1230-report.md. Before the bake: one independent review.

## Note 2026-12-30

Tests: 8 of 8 rented smokes passed on 839db404e6 (both fixes together), nothing baked. Still without an independent review; the hand-over stage a Hardening worker wrote was taken back. Free for the House kit track to pick up.

## Note 2026-12-30

Reviewed by House kit by reading (builder: Hardening). On branch house-kit/after-bake2-1230 @ c8214242b8, for the bake after Bake 2. Code and statement sound; land and hand-layer tests pass. Two things only the new bake shows: the town's miniature has its own quays and strip of sea at its feet, so at 5.2 it may read as a harbour on top of a cliff; and tools.house_lab.havens_small must be rebuilt on the raised land, or the model keeps the old ground. Look from bridge 257 west, beach 1367 and the sea before closing.

## Note 2026-12-30

Gate of house-kit/after-bake2-1230 @ c8214242b8 on the old world: red (7 Python modules, 5 smokes, none names a file of these three fixes). To be gated again once Bake 2 is on main; not handed over for landing before that.

## House kit check 2026-12-30

Fix a8ddc2412d is on main. In tonight's world the Grey Havens lie at 5.23 beside the bridge at 5.27 (room 256). Read from the baked data.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
