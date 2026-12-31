---
id: "MAPEDIT.1789"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "98ae7f8d2f5ddb7c008e208d517a1490"
requested_at: "2026-12-30T00:13:10Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Check the reported room after the next bake"}
topic_plan: "self"
fast_check: "python test of the rule or hand rows"
deep_check: "look at the baked room"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "in-progress"
branch: "mapedit/1789-path-up-1230"
worktree: "mume3d-last-mapedits-1229"
stage_note: "fix written by Hardening (839db404e6), taken over for review, gate and hand-over; bake after Bake 2"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/1789-path-up-1230", "started": "2026-12-30T01:38:43Z"}
---

# MAPEDIT.1789 — path is exit UP

## Request and captured context

```json
{
  "context": {
    "current_room": "108250",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108250"
  },
  "created_at": "2026-12-30T00:13:10Z",
  "description": "path is exit UP",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 205208,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 323,
      "looking_down_degrees": 26.6,
      "position": [
        1432.41,
        15.61,
        857.97
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "98ae7f8d2f5ddb7c008e208d517a1490",
  "rooms": [
    {
      "authored": {
        "centre": [
          115,
          -88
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
          115,
          -88,
          1.8333899974823
        ]
      },
      "key": "mume:5070282",
      "map_id": "108250",
      "mmapper_cell": [
        115,
        -88,
        0
      ],
      "name": "At the Foot of the Scarp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:13:16.201Z"
  }
}
```

## What the picture shows

**View:** The camera is at about height 15.6, looking north-west (heading 323°) and tilted about 27° down, with a 40° field of view. It is looking at room 108250, "At the Foot of the Scarp", which is also the player's current room.

**What is drawn:**
- **Ground:** Green grass covers the floor of the room, with a grey stone slab lying at ground level in the lower left.
- **Cliff:** A tall, pale grey-pink rock face fills the upper left, behind the player (north-west).
- **Wall:** A long rounded-block stone wall runs across the upper right, on the far side.
- **Door panel:** An upright brown wooden slab stands against the cliff, left of centre, at ground level. A cyan "path" label and a small up-arrow sit at its base, with a cyan selection ring at the player's feet.
- **Props and figures:** Pine trees stand left of centre. The player stands in the middle. A grey wolf and a boar cub are on the right.
- **Exit markers:** A floating "E" sits on the left, and a floating "D" sits on the right near the boar cub.

**What looks wrong against the request:**
- The "path" exit is drawn as an upright door panel standing against the cliff, not as an up exit. Its label and arrow are at ground level.
- The exit marker on the right reads "D" (down), but the transcript shows the room's exits as east, south and (up). The up exit is therefore mislabelled as down.

**Also seen:** The grey stone slab at lower left looks like a loose piece floating on the ground.

**Likely target:** The request most likely points at the "path" exit in room 108250, "At the Foot of the Scarp", and its "D" marker. I am fairly confident (about 80%) because the transcript confirms the path was found with "open path" and that the room has an up exit. The door panel placement and the "D" marker are visible in the picture; the exact cause in the data is a guess.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The up exit named path of room 108250 reads as a path going up the scarp, not a door panel on level ground.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1789.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-30

Goes into the bake after Bake 2 (package wide1230 was frozen before this report).

## Note 2026-12-30

The user, 2026-12-30: "Tickets and send to corresponding sessions". Goes to the session Mapedit tickets. Fix written by Hardening, not reviewed, needs a bake: commit 839db404e6 on origin/mapedit/reports-map-1230 (every up or down way named path is cut as a path up the face; two pairs change, 108250/108251 and 2004/2005). Tests and views: storage/tmp/hardening/swarm/map-1230-report.md. Before the bake: one independent review.

## Note 2026-12-30

Independent review of aa9a6deb1f (the fix of 839db404e6 on its own branch): FIX FIRST. Right: an unfound path shows nothing; only 108250/108251 and 2004/2005 change, both to a path cut up the face; 145 tests pass. To do before the gate: 1. a found, closed path must take a click and a hover as a lid does today, the drawn path itself is the target, with a game test; 2. found_of() gives no rock look for a way without a lid, with a test; 3. the same two rules in tools/found_gd/edges/door_look.gd. Then the gate and the hand-over for the bake after Bake 2.

## Note 2026-12-30

Second review: FIX FIRST only for the test's call of a hover helper main had removed; fixed on fda46bebda, gate running. The three points of the first review are solved; an unfound path has no hit, hover or name from either room. Not covered by a test: that no plank stand-in lid is built for leaf none (room_exits.gd build_vertical_door). After the bake take pictures, found: 108250 up, 108251 down, 2004/2005, and look for a lid there. The door 7430 north / 7457 south loses its rock face once found; a hand entry says that way is walked through.

## Note 2026-12-30

Handed over for the next bake: fda46bebda, gate passed. Pictures after the bake.

## Note 2026-12-30

The user, 2026-12-30: "Land everything, orga decides when it goes in, i will take a look later". The coordinator sets the time; the ticket stays open for the user's look.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1789u, m1789d, path found: the path is cut up the rock face, no plank lid. Waits for the user's own look.
