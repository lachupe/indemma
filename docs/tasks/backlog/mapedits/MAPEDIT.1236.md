---
id: "MAPEDIT.1236"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1f720ed1577b4e2ba1fd2bbb94b1b41c"
requested_at: "2026-11-25T23:59:54Z"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "9bf6695e-0156-4aee-ac21-2d436372b403", "House kit", "Mapedits", "mapedit-1236"]
landed: "ab5f29367ac7 2026-12-25"
landed_work: "474eeffc6589"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1236 — causeway? where is it though?

## Request and captured context

```json
{
  "context": {
    "current_room": "118667",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118667"
  },
  "created_at": "2026-11-25T23:59:54Z",
  "description": "causeway? where is it though?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "1f720ed1577b4e2ba1fd2bbb94b1b41c",
  "rooms": [
    {
      "authored": {
        "centre": [
          340,
          -139
        ],
        "frame": "space:the-ancient-broken-road-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-ancient-broken-road-2",
        "position": [
          340,
          -139,
          0
        ]
      },
      "key": "mume:7200729",
      "map_id": "118667",
      "mmapper_cell": [
        340,
        -139,
        0
      ],
      "name": "Ancient Stone Walkway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:59:59.307Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker me-1201d, 2026-12-01 (branch mapedit/places-other-1201): the walkway rooms 118667, 118668, 118675, 118679, 118680 state "A stone causeway perfectly level and smooth ... Dust and rubble have been swept to the edges" (118676: "paved with wooden planks"): a stated floor in a cave the bake does not draw, block B9 (FIX.444, stated floors read by no stage); left for the Caves session.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.747 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Cause (proven from data): 118667 states 'A stone causeway perfectly level and smooth has been laid here', its reading gives no floor, and the room is 'built' (not cave shell), so the cave's own ground was drawn; FIX.747 does not cover this room. Changed: hand materials flagstones on 118667, 118668, 118675 (data/overlays/readings.json). Still missing: 118679 and 118680 (also 'Ancient Stone Walkway') are shell rooms and need FIX.747. Needs a bake, not seen in a picture. Branch claude/mapedit-1236-87df97 @ 0cb302a8f8. View: causeway:118667:orbit:0:0.8:20

## The user's decision 2026-12-24

The user, asked whether laid floors are enough or the walkway is raised: "The room must have, i guess, dwarven causeway (not sure about dwarven) with darkness chasm around it." So 118667 is a raised causeway over a dark chasm; the laid flagstones alone (on main since b0bf5cc589) do not answer it. Decided by the lead, not by the user: dwarven masonry (deep under the Misty Mountains; "laid here", "perfectly level and smooth"; the elf statue at 118665 is the only other culture in the words); the same for the two stone walkway rooms joined to it, 118668 and 118675, since a chasm round one of three joined rooms would stop at the cell line; the walls with torches the words name stay, beyond the chasm.

## Passed to House kit 2026-12-24

The user: "Better pass this ticket to house kit session. It will likely do similar things in moria". Nothing of the raised causeway is built. To look at first: ks2_dwarven_causeway_span and ks2_dwarven_causeway_corner (data/props/bridges.json, used on the Great Causeway 12132, 12139, 12133; about 16 m long, 8 m wide; no piece for a three-way junction, which 118667 is: N 118675, S 118668, E 118664); the dry bridge 118677 beside it for its chasm; tests/chasm_smoke.gd. Every exit stays reached at floor height; the walls with torches stand beyond the chasm. The user wants to see the look before it lands.

## Released 2026-12-24

passed to House kit on the user's word of 2026-12-24

## Look ready, 2026-12-24

Branch feat/walkway-causeway-1236-1224 @ 7a2711742f; sheet storage/topics/feat-633/review-43/claude-1221/causeway-1236/sheet.png; waits for the user's look. bridge_placeholders_smoke to be rerun; review to look at its junction exemption. Needs a bake. Walls: FIX.1676.

## The user's answer, 24 December: land

Asked about dwarven stone for the causeway in 118667, 118668 and 118675: > land The faults seen on the same sheet are FIX.1676.

## Run 4 of the trial, ready for review and bake (16de3ced15)

Tip feat/walkway-causeway-1236-1224 @ 16de3ced15 (trial tmp/causeway-1236-shots-1224 @ 298b4365a5 never lands). Rented run: compile, bridge_placeholders, dry_bridge_floor, stand_ins, cave_mouths, chasm, lighting, prop_floor_clear, meshy_looks pass; architecture failed once (room_meta count of map_props.gd 10 vs 9 from get_meta seated); repaired by a presence marker (has_meta), rerun of architecture, bridge_placeholders, prop_floor_clear: 3 of 3 pass. Pictures (play-118675, rock-tip, rock-side, bend): the white rock stands out of the east wall of 118675, broken off, lit by the room, cream to blue-grey, no boulder, dark chasm bed, no tear or gap, torches on the walls. The wall's dark seams show in today's views too (wall relief). Sheet: storage/topics/feat-633/review-43/claude-1221/causeway-1236/sheet.png. Bake must show, without the trial: bridge flag true on 118667, 118668, 118675; the tee twice and the bend; the white rock on 118675's east wall, no boulder; no rubble heaps in 118668; torches on the walls; the black chasm bed. Squarish cave joins stay with FIX.1676.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
