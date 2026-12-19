---
id: "MAPEDIT.1471"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e3226f29ee0ab6f57ba619a2231fa277"
requested_at: "2026-12-17T21:12:47Z"
verification: {"visual": "from 13228 looking south two huts stand west of the entrance; the temple keeps one roof; one_building_smoke passes"}
topic_plan: "self"
fast_check: "one_building_smoke"
deep_check: "one_building_map_smoke at landing; pictures after the package bake"
implementers: ["873b9f1d-310f-45ef-867d-815f00dfdacd"]
stage: "gate"
branch: "claude/mapedit-1471-1470-1465-973457@29638f99f894c0554874b7302d5b747a7b513357"
assignment: {"session": "873b9f1d-310f-45ef-867d-815f00dfdacd", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T19:19:07Z"}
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

- From 13228 looking south, the Dog Cage 13227 and the Dunlending Hut 13229 west of the entrance stand as two huts, not one large one; every hut room of the village is its own building.
- The east priest's temple (Last Bridge Fortress, 5704 with Dark Hallway) still stands under one roof (its hand one_roof line).
- The ground under the huts is FIX.1289's acceptance, not this ticket's.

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
