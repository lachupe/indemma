---
id: "MAPEDIT.1471"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e3226f29ee0ab6f57ba619a2231fa277"
requested_at: "2026-12-17T21:12:47Z"
verification: {"visual": "Verify requested layout/visual fix in reported room after bake"}
topic_plan: "self"
fast_check: "place_by_hand.py check and unit tests"
deep_check: "visual capture of reported room after bake"
implementers: ["60a59fa4", "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "873b9f1d-310f-45ef-867d-815f00dfdacd", "Laptop stabilization", "agy-ca702afd"]
landed: "29638f99f894 2026-12-20"
visual_proof: {"landed": "29638f99f894 2026-12-20", "scope": "67b62f2776bd4e973700c0b02f85eebef47e765acd5e3effb2d97331d4509f5e", "cameras": ["13228|5012.28:9.36:2366.86:192.4:14.3"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1471/46d6c935680f5620c964ac05883eb2a1c80e0e3f2c676da8582b400a99db5065-2026-12-24-13228-player.png", "<keep>/finds/after-pictures/MAPEDIT.1471/5091a39388b65c61b96aac5028954a9126691835d9168f6e312236fb229b31ba-2026-12-24-13228-side-west.png", "<keep>/finds/after-pictures/MAPEDIT.1471/02028b49856e62e20a17e7b5b4da280c7c45b2e89d79349789c19156c8c1ba7b-2026-12-24-13228-overview.png"], "condition": "Verify requested layout/visual fix in reported room after bake", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the ground around the village is now continuous sand/grass with no dark broken patch (13228-player, 13228-side-west, 13228-overview), and the west side now has two thatched huts (13228-overview left column, 13228-side-west shows two huts)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1471 — ground is still broken. And also there is just one house to the west. But there are two rooms and ac

## Request and captured context

```json
{
  "context": {
    "current_room": "13228",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13228"
  },
  "created_at": "2026-12-17T21:12:47Z",
  "description": "ground is still broken. And also there is just one house to the west. But there are two rooms and actually two huts.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 85098,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 192.4,
      "looking_down_degrees": 14.3,
      "position": [
        5012.28,
        9.36,
        2366.86
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e3226f29ee0ab6f57ba619a2231fa277",
  "rooms": [
    {
      "authored": {
        "centre": [
          339,
          -185
        ],
        "frame": "space:dunlending-hut",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          339,
          -185,
          0
        ]
      },
      "key": "mume:15742969",
      "map_id": "13228",
      "mmapper_cell": [
        339,
        -185,
        0
      ],
      "name": "Entrance to a Village"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:12:53.217Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands south of the village, looking roughly south (heading 192°, slightly west of south), from a high angle (about 14° down). The player's marker stands in the middle of the tan courtyard, probably in room 13228, "Entrance to a Village", which is the only captured room.

**2. What is drawn:**
- **Ground:** A tan, sandy rectangle fills the centre. Dark slate-blue flat areas surround the huts and run along the right side and behind the far hut. Grass-green ground lies beyond the palisade on the left and along the bottom.
- **Huts:** Two round, thatched huts with stone bases. The far one sits north of centre with a dark doorway. The large near one is on the right, which is west from this heading, with a small window.
- **Walls:** Wooden palisade fences enclose the area. On the left, a low fence with posts and a rail runs across the middle. A semi-transparent grey wall section with gate-like posts sits at the front centre.
- **Props:** A haystack-like mound and rocks on the left, a stone well or post near the far hut, a stone trough or slab near the right of the figure, a small campfire on the left, and a flat grey plate in the courtyard.
- **Figure:** A dark robed figure stands on a cyan ring in the centre.
- **Label:** A faint label near the top centre, hard to read.

**3. What looks wrong against the request:**
- **Ground:** The tan floor does not reach the huts' bases. The dark blue areas look like an unfinished or wrong ground surface, which fits "ground is still broken".
- **Huts and rooms:** Two huts are drawn, but only one room (13228) is captured. The request says there should be two rooms, one per hut. The large west hut is probably the one the request means.
- **Also seen:** The translucent front wall and gate look like a floating or ghosted piece. A grey slab and the grey plate in the courtyard look stray. The dark ground patches may be overlapping floor pieces.

**4. Likely target:** Room 13228 "Entrance to a Village" (map id 13228), with high confidence, since it is the viewed room. The ground problem is most likely the dark blue patches. The missing second room is probably the far north hut, which is not in the captured rooms (medium confidence, as the picture cannot show its room id).

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Room 13228 has unbroken ground and two distinct huts/houses to the west matching the two rooms.
- Capture rooms: 13228

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1471.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## The user's answer 2026-12-19 (touching rooms in an instance)

Asked whether roofed rooms that only touch inside an instance should keep joining into one building (MapBuildings.joined(), commit 24d2ebd8d5 for MAPEDIT.1427), which made the Dog Cage 13227 and Dunlending Hut 13229 one round hut, the user answered: "temple is special case - we know it is one building, we added them into one instance ourself."
Decision: rooms in an instance join into one building only by their ways, as in the world; the touching join goes. The temple of MAPEDIT.1427 (5704 Entrance Hall) stays one building by an explicit hand line, because we placed it in one instance ourselves.

The user, confirming (2026-12-19): "Yes, only by rule two separate huts or buildings are joined". Two separate huts or buildings become one only through a rule (the explicit hand join, like the temple), never because they touch.

## Root cause and change (2026-12-19)

- One hut to the west: ADR 0334's rule (MapBuildings.joined(): inside an instance every roofed room beside another is one building) joined the Dog Cage 13227 and the Dunlending Hut 13229 under one round hut. By the user's answer (ADR 0434) touching rooms in an instance are separate buildings; a way between huts is a door between them (inside an instance ways join only rooms stacked over each other, so the Chieftain's Quarters 13233, Storage Hut 13234 and Private Corral 13235 are three buildings too). The temple keeps one roof by a hand's `one_roof` (spec tools/place_by_hand/mapedit1471_one_roof.json). Branch claude/mapedit-1471-1470-1465-973457.
- Ground under the huts: FIX.1289 (the class of MAPEDIT.1390), not in this branch.
- Pictures after the package bake: 13228 looking south (two huts west, the cage and the hut), 13230 from above.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1471/46d6c935680f5620c964ac05883eb2a1c80e0e3f2c676da8582b400a99db5065-2026-12-24-13228-player.png
- <keep>/finds/after-pictures/MAPEDIT.1471/5091a39388b65c61b96aac5028954a9126691835d9168f6e312236fb229b31ba-2026-12-24-13228-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1471/02028b49856e62e20a17e7b5b4da280c7c45b2e89d79349789c19156c8c1ba7b-2026-12-24-13228-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
