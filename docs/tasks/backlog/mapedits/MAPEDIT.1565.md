---
id: "MAPEDIT.1565"
kind: "mapedit"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5021787ae47b7c365f5951adbda931f9"
requested_at: "2026-12-27T00:10:23Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "focused test of the changed rule"
deep_check: "fresh review, and the stored camera view after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Havens mapedits", "Ten map edits 1227", "dde89bf7-a5a8-4a42-b994-209da2021bfc"]
landed: "453ea1a01a5f 2026-12-29"
landed_work: "0443c7f06cf0"
review: {"reviewer": "independent Sonnet review", "model": "claude-sonnet-5-5", "day": "2026-12-28", "sha": "9fccad7c4f6b", "verdict": "land", "check": ["test_cave_passages.py"], "source": "<storage>/mapedits-1227/ten/review-1565-river-2.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80", "landed": "453ea1a01a5f 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1565 — This is not a city-walls tunnel, this is a natural passage for the river

## Request and captured context

```json
{
  "context": {
    "current_room": "100528",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "100528"
  },
  "created_at": "2026-12-27T00:10:23Z",
  "description": "This is not a city-walls tunnel, this is a natural passage for the river",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 168320,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 4.2,
      "looking_down_degrees": 44.1,
      "position": [
        574.9,
        10.74,
        658.06
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5021787ae47b7c365f5951adbda931f9",
  "rooms": [
    {
      "authored": {
        "centre": [
          62,
          -75
        ],
        "frame": "space:within-a-rocky-passage",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:within-a-rocky-passage",
        "position": [
          62,
          -75,
          -1
        ]
      },
      "key": "mume:15222853",
      "map_id": "100528",
      "mmapper_cell": [
        62,
        -75,
        -1
      ],
      "name": "Within a Rocky Passage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:10:33.475Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at about height 10.7, looking down about 44° and facing roughly north (heading 4.2°). The viewed room is #100528, "Within a Rocky Passage," and the player stands near the centre of it, marked by a cyan ring on the ground.

**2. What is drawn:**
- **Ground:** Dark brown earth scattered with pebbles and reddish-orange debris covers the whole floor. No water surface is visible.
- **Walls:** Tall tan, block-cut walls enclose the room on all sides. The north wall is the largest. Its top edge has notched, battlement-like crenellations, and the upper courses look like masonry.
- **West side:** An arched opening with a dark pile of rubble at its base. A blue arrow labelled "CLIMB" points west out of the room, and a floating label reads "Amidst Rough Waters."
- **Other:** No stairs, buildings, figures other than the player, or props are clearly visible. The minimap in the top right shows the same room with a white position marker.

**3. What looks wrong against the request:** The request says this is a natural river passage, not a city-walls tunnel. The walls are drawn as worked, battlemented masonry, which reads as city walls. They should be smooth rock walls, rounded and molded by water, with no crenellations. The floor should carry a stream. The room text says "Drawn: stream," but no water is visible. The description also says the passage reaches the outside to the west with a steep drop, but the west side shows a climbable arch rather than a drop.

Also seen: the "Missing: outside west" and "large bridge south" entries show exits or features that are not drawn. The "rock" description is listed as read but not drawn. The west opening looks like a wall gap with rubble, not a clear exit.

**4. Likely target:** Room #100528 "Within a Rocky Passage" (map key mume:15222853), which is the viewed and current room. Confidence is high (about 90%) that this is the room in question. The wall geometry and missing stream are the likely pieces the request points at.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Room 100528 reads as a natural rock passage for the river: rock walls, no masonry courses or crenellations.
- The water the room describes runs through it.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1565.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Havens 2026-12-27

Done (branch claude/mapedit-havens-1227-118c91): rock the words say water shaped is living rock (tools/readings_materials.py; also 1384, 109452, 113121, 123223) and a hollow water room's closed sides are rock, not stone (boundary.py, seen only after a bake). Evidence: test_readings_materials, test_side_provenance; picture: the passage is a rock shell with no masonry. NOT done, so this ticket stays open: no water is drawn. Cause: bake/room_rules/room_facts/floor.py floor_terrain gives a room with masonry 'natural' a CAVERN floor even when its own terrain is water. That rule dries about 267 water rooms (lakes, underground rivers); changing it is a separate piece of work.

## Water, 2026-12-27

The missing water is FIX.2082; this ticket stays open until water runs through 100528.

## Correction, 2026-12-27

FIX.2082 does not cover 100528, and the earlier note naming it as this room's water cause was wrong. The floor rule run on main e741f3eda2 lays 100528 as WATER already (it is not a rock-floor room there or on branch claude/mapedit-havens-1227-118c91); 15310, 121052 and 117975 are laid CAVERN, so the fault is real for them. Yet the picture of 100528 on integration/rivendell-finish-1227 showed a dry pebble floor. Why is NOT established. Left: picture 100528 on main's world and, if still dry, find the cause (the water sheet, its level, or the shell floor over it).

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

o100528, w100528: walls are natural rock on main now; NOT met: the floor is dry pebbles, no water. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Independent review 2026-12-27 · 38a3e6f7af · independent Sonnet review

- reviewer: independent Sonnet review
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: 38a3e6f7af
- verdict: land
- check: place_floor_smoke
- source: <storage>/mapedits-1227/ten/review-1533-1565.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Note 2026-12-27

Cause of the dry floor: the empty cells round a room in its own space counted as open land, so a lone water room's shore level stayed at 0.5625, under the 0.6 that draws water. Round an underground room they now count as rock (needs a bake). About 35 other underground water rooms had the same fault. About 10 lone water rooms under the open sky in their own space (such as 119686, 104402, 102845) stay dry: not covered by this change.

## Picture 2026-12-28, main 6bd69ee953 (nb4 bake)

100528: rock walls, and the water now covers the floor from wall to wall (the light mirrors in it, the pebbles show through). The water is very clear, so from above it can still be taken for a wet pebble floor: for the user's look. Pictures: <storage>/rented/results/mapedit-1132-1227-1228-074907-3181020/pics/passage.png and passagein.png.

## The user's look, 2026-12-28

> It goes from south to the west. And the passage should be bigger it think. The whole river flows through it

Read as: the river enters 100528 from the south (1384, where it "plummets towards the north into darkness") and leaves west down the
drop to 104381 ("gushes out of a hole halfway up the eastern rockwall"). The hollow, its ways and both openings are to be sized for the
whole river. Today: one 16 m room, ways 5.2 wide (cave_way_size.WAY_NARROW), ceiling 3.5 to 4.3, openings 4.0 (south) and 5.4 | 4.0 (west).

Added acceptance:
- The water runs as one bend from the south opening to the west opening, moving that way.
- The passage and both openings are about as wide as the river under the bridge at 1384, with a clearly higher roof.
- The water leaves through the west opening (its fall down to 104381 is MAPEDIT.1580).

## Built 2026-12-28, f02b6da794 (seen only after a bake)

- The passage is 8 wide and 6.5 high (was 5.2 and about 4).
- Its two ways out are cut 8 wide, without timber posts, and the hole under the bridge at 1384 is drawn as large as its way.
- The water moves at the pace of rapids and turns from the south opening to the west one.

The first review held it: the openings had stayed narrow and the turn was mirrored; both are corrected in this commit.

Left: the water falling from the west opening to 104381 is not built, and there is no picture of the size or the movement yet.

## Independent review 2026-12-28 · 9fccad7c4f6b · independent Sonnet review

- reviewer: independent Sonnet review
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: 9fccad7c4f6b
- verdict: land
- check: test_cave_passages.py
- source: <storage>/mapedits-1227/ten/review-1565-river-2.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

The fall to 104381 is its own ticket now, MAPEDIT.1580. Tip 9fccad7c4f: gate passed, second review LAND.

## Note 2026-12-29

Missed the night bake nb10 (2026-12-28): the hand-over went to the session Bake instead of the coordinator. Goes in the 13:00 bake of 2026-12-29: after nb10 lands, merge main and send PLEASE LAND to the coordinator. Not baked or pictured yet.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
