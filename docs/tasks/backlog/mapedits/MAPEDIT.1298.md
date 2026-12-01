---
id: "MAPEDIT.1298"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "597bf18fa1228de71434d5e7f23af939"
requested_at: "2026-11-28T11:35:29Z"
stage: "shots"
branch: "fix/guardpost-and-116725"
stage_note: "landed on main: aa0722fe4 (2026-11-29) names it; branch fix/guardpost-and-116725 gone; nothing reopened it (ticket cleanup 2026-12-01)"
---

# MAPEDIT.1298 — and change of plans. take this room, room 1s and 1s one up. Take them out of the instance and align 

## Request and captured context

```json
{
  "context": {
    "current_room": "11446",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11446"
  },
  "created_at": "2026-11-28T11:35:29Z",
  "description": "and change of plans. take this room, room 1s and 1s one up. Take them out of the instance and align according to the parent room west. The castle icon shall be recreated and will take two rooms, One west of 11427 and another north of this room. This should align, i think",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 39536,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 20.9,
      "looking_down_degrees": 31.3,
      "position": [
        3253.83,
        45.28,
        2305.38
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "597bf18fa1228de71434d5e7f23af939",
  "rooms": [
    {
      "authored": {
        "centre": [
          231,
          -175
        ],
        "frame": "space:the-entrance-hall-3",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-entrance-hall-3",
        "position": [
          231,
          -175,
          0
        ]
      },
      "key": "mume:12314225",
      "map_id": "11446",
      "mmapper_cell": [
        231,
        -175,
        0
      ],
      "name": "At the Outer Castlegate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:35:41.147Z"
  }
}
```

## What the picture shows

**View:** The camera sits high above the complex, looking down about 31° from a heading of about 21°, which is a little east of north. The viewed and likely current room is 11446, "At the Outer Castlegate", which is the walled cobbled courtyard in the lower centre of the picture.

**What is drawn:**
- **Ground:** a flat olive-green plane with a hazy sky gradient at the top. Its far edge is a sharp straight line across the top of the picture.
- **Viewed room (11446), near/lower centre:** a square walled courtyard with a grey cobbled floor. The walls are pale grey stone with pilasters. An arched wooden gate is in the north wall, with a worn dirt track leading into it. A stone stair rises against the east side. A dark opening sits in the south-east wall near the bottom edge.
- **North of the courtyard:** a low stone wall runs west-east across the middle, with a squat stone pillar on its west end. A dirt path runs north-west to a rubble and grass edge with dotted boundary markers.
- **Buildings, further north:** a tan pyramidal-roofed hall with a wooden door and a thin pole on top (top-left-centre). A long grey-shingled hall stands to its east, and a longer brown-shingled hall sits in front of it to the right.
- **Props and figures:** a small reddish figure on the dirt path, and a small white arrow on the courtyard floor.

**What looks wrong against the request:** the request asks for rooms to be taken out of the instance and aligned to the parent room's west. The picture shows the brown-roofed hall overlapping the grey-roofed hall and cutting into the tan building's wall line, so the building blocks do not sit cleanly against each other.

**Also seen:**
- Roof slabs clip into neighbouring walls.
- A dotted outline appears on the ground north-east of the tan building.
- A small white arrow stands in the courtyard, likely an exit marker.
- The ground plane's edge is visible at the top.

**Likely target:** room 11446 (At the Outer Castlegate) and the building block around it. Confidence is moderate. Only this one room is captured, so the "1s" rooms and 11427 cannot be identified from the context.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Work 2026-11-28 (Cities Icons session, branch feat/minhiriath-cabin-trunk)

11446, 11451 and 11450 leave space:the-entrance-hall-3 (spec mapedit_1116_castle_gate.json, line replaced whole); space:old-guardpost accepted again (the small tower south of the road); the castle's way in is 11446 north; the icon gem.minhiriath-castle (own branch after this one lands, since its rooms need the bake first) on (231..232,-174): grey-castle kit wall 6 m, gatehouse south over 11446, round tower NE, keep back-east (castle_keep_grey 0.4); the whole-castle model is no longer drawn. ADR 0158. To check live: size and the keep's facing.

## Verdict on the s1128l pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128l)

FAIL, back to fixing (the tower only). The castle's gate from At the Outer Castlegate 11446 is right (gates/11446-eyes0: the
grey gatehouse with its portcullis and crenellated walls). Looking south from 11446 (gates/11446-eyes180) the Old Guardpost
(11451/11450, the rule's tower space, accepted again by this ticket) is not a tower: a wide flat hipped roof over a dark block
and a stair, on a ring of dark blocks. The tower needs an explicit model: an installed small stone tower (ks2_tower_small_mannish
or mapedit_roofless_watchtower), its top 11450 "a turretted wall on all sides".

## Verdict on the s1128m pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128m/cities)

PASS, to the user. Looking south from At the Outer Castlegate 11446 (cities/11446-eyes180) the Old Guardpost is a round dark Numenorean stone tower with an arched door, on open ground beside the road.

## Work 2026-11-30 (castle island east, worker on feat/minhiriath-castle-move-1130)

The user (2026-11-30): "Why is the forest patch and the castle NOT moved east, close to the entrance". The whole island
moves (+4,+4) beside the castle wall rooms 11426/11427, spec `tools/place_by_hand/mapedit_1298_castle_island_east.json`:
At the Outer Castlegate 11446 (231,-175 -> 235,-171), Old Guardpost 11451 and Atop the Tower 11450 (231..232,-176 ->
235..236,-172), At the Old Well 99279 (230,-175 -> 234,-171), Forest Border 99278 (230,-174 -> 234,-170), Deep in the
Forest 99265..99270 (229..230,-173..-171 -> 233..234,-169..-167). The castle icon gem.minhiriath-castle now stands on
(235,-170),(236,-170) (one north of 11446, one west of 11427); the portals of space:the-entrance-hall-3 and
space:old-guardpost moved with their rooms. Inner buildings of the icon (installed pieces only): the keep is drawn at
0.3 (was 0.4) to free a strip beside the gatehouse (the 14 m gatehouse fills the yard east of it); the Old Barracks
(fornost_barracks_roofless) and the Castle Stables (stand-in: urgent_village_house_timber_mannish) stand in it, the way
from the gate to the keep door left open. To check live: the island beside the wall, the forest's north way to 11368, the
yard.
