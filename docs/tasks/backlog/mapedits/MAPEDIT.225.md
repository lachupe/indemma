---
id: "MAPEDIT.225"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "55506c41fa5549baab05bf01f79bd2d2"
requested_at: "2026-10-31T14:10:35Z"
closed: "2026-11-18"
---

# MAPEDIT.225 — Old Outpost #1310 (exits south, down; 'high above the plains', 'west behind the wall a steep cliff',

## Request and captured context

```json
{
  "context": {
    "current_room": "1310",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "1310"
  },
  "created_at": "2026-10-31T14:10:35Z",
  "description": "Old Outpost #1310 (exits south, down; 'high above the plains', 'west behind the wall a steep cliff', 'north is the highest point on the hills', 'in the face of the rock an entry way is hewn leading down into darkness'). Relatively complex re-layout, user's full plan:\n#1310 belongs to a miniature. The miniature placement worked well and the terrain fits, but a miniature is not needed here. Dissolve it: place its rooms in the world.\n1. Room 1322 becomes an instance.\n2. 1322's terrain cell becomes a hill or rock. The exit west from 943 into the new hill gets an instance entry, preferably the 'drawing on the wall' type (entrance drawn on the rock face).\n3. Room 1310 sits above, on top of that hill.\n4. Rooms 1315 and 1314 move one more cell east.\n5. The remaining rooms of the former miniature expand and take the freed space; there is enough room.\nKeep the cliff west of the wall and the 'highest point' reading from 1310's description.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "55506c41fa5549baab05bf01f79bd2d2",
  "rooms": [
    {
      "authored": {
        "centre": [
          76.0,
          -69.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          76.0,
          -69.0,
          0.0
        ]
      },
      "key": "mume:7646365",
      "map_id": "1310",
      "mmapper_cell": [
        76,
        -58,
        0
      ],
      "name": "Old Outpost"
    },
    {
      "authored": {
        "centre": [
          76.0,
          -68.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          76.0,
          -68.0,
          0.0
        ]
      },
      "key": "mume:598193",
      "map_id": "1322",
      "mmapper_cell": [
        76,
        -68,
        0
      ],
      "name": "Secret Way"
    },
    {
      "authored": {
        "centre": [
          77.0,
          -68.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          77.0,
          -68.0,
          0.0
        ]
      },
      "key": "mume:12839659",
      "map_id": "943",
      "mmapper_cell": [
        77,
        -68,
        0
      ],
      "name": "Worn Trail Descending Down to a Glen"
    },
    {
      "authored": {
        "centre": [
          77.0,
          -70.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          77.0,
          -70.0,
          0.0
        ]
      },
      "key": "mume:12488060",
      "map_id": "1315",
      "mmapper_cell": [
        78,
        -59,
        0
      ],
      "name": "Tall Hill"
    },
    {
      "authored": {
        "centre": [
          77.0,
          -70.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          77.0,
          -70.0,
          0.0
        ]
      },
      "key": "mume:204704",
      "map_id": "1314",
      "mmapper_cell": [
        78,
        -60,
        0
      ],
      "name": "Tall Hill"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_east_lhun.json. space:old-outpost rejected: its seven rooms world rooms at MMapper's layout, 1310 on Secret Way 1322's cell, 1314/1315 one more east; space:secret-way: 1322 an instance entered west from 943, the way in drawn on the rock (943 door_looks west inlay); HS.93/94: 1310 at least 3 over 943 and 1.5 over 1311 (the hill). Heights show after the next bake. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Correction: the hill's height statements (1310 at least 3 over 943 and 1.5 over 1311) are NOT in the branch: the quick gate checks hand statements against the baked world, so they wait for the next bake. Their text: storage/mapedit-batch/2026-10-31/held-heights.json. Until then 1310 stands at the trail's level.

Follow-up (2026-11-01, optional polish "entrance gap by the gate a little narrower"): NOT changed. No note, spec or overlay line states a gap width for 1310. The only gate on this hill is the inlay door on Worn Trail 943's west side (layout_hand.json mume:12839659 door_sizes west 0.5, src/runtime/rooms/inlay_door.gd), whose size scales the whole face (its height too, which HS.102 reckons with), so narrowing it is a taste choice on a look nobody has described; the user should name the number or look first (a smaller door_sizes, for example 0.42, is the knob). Visual acceptance: pending.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> All aside for the instance entrance works. The entrance stand in the middle if the room, known issue, but needs to be checked

## Round 2 2026-11-15 (worker me1115a): no placement change; the user says all but the instance entrance works, and that stands in the middle of the room (the entrance worker's scope: position of instance entrance pieces). Left in fixing for that worker; recheck 1322/943 after it lands.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint as before: the way down in 1310 is a floor grate standing inside the room east of the middle, not at an edge or against the rock, and beside it stands a black board on two posts with grey squares (looks like an unfinished piece). The hill, the cliff west and the barred entrance in the hill's face look right.

Look at: room 1310, the grate and the black board east of the middle: 1310-close.png, 1310-side-west.png

Pictures:
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.225/1310-play-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.225/1310-play-west.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.225/1310-side-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.225/1310-side-west.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.225/1310-up.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.225/1310-down.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.225/1310-overview.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.225/1310-close.png

## Round 3 2026-11-16 (branch fix/entrance-shots)

The screenshot check after m1115at failed it: 1310's way down to Secret Way 1322 was a floor grate (the room's own
climb down: RoomWaysBuilder's lining and holds) at the rules' spot east of the middle; the black board on posts
beside it is the plaque of 1310's words ("A plaque hangs on the old ruined wall"), not an entrance piece.
1310's words put the way down at the north: "North is the highest point on the hills and in the face of the rock
entry way is hewn leading down into darkness." A hand place now stands it at the middle of the north side, 4.5 north
of the room's middle, facing 180 as the default way down (data/overlays/layout_hand.json mume:7646365 `place`
exit:down; the same line in tools/place_by_hand/hand_20261031_east_lhun.json, written by hand: the tool's apply needs
a Godot probe, and runs were off). Undo: drop the `place` field of mume:7646365 and the spec's second map:1310 entry.

Left (not in this slice): the way's kind is still a climb read from the words (edges.json `way` climb, rock), so it
draws as a pit with holds at the north side; the words' "entry way is hewn" wants a hewn way (stairs in rock),
which changes the edges bake: a ticket of its own. Visual acceptance: pending (1310-close, 1310-side-west).

## Acceptance 2026-11-17: done

The user's words (tools/accept.py, 2026-11-17-1543.json):

> Well done!

Epic: FEAT.272 (exits down and up), 2026-11-17
