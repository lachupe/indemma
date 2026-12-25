---
id: "MAPEDIT.683"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0801de21c085f149303ef11ed5addf6f"
requested_at: "2026-11-13T21:23:56Z"
implementers: ["76f6b76b-fe9c-4e47-9024-81dfa08b8711", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-683"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.683 — This whole place is a castle, ruined castle, with rubble and castle walls. I assume of numenor origi

## Request and captured context

```json
{
  "context": {
    "current_room": "5047",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5047"
  },
  "created_at": "2026-11-13T21:23:56Z",
  "description": "This whole place is a castle, ruined castle, with rubble and castle walls. I assume of numenor origin. This room and up of it too. We likely need a better UP exit ladder or stair for such places.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0801de21c085f149303ef11ed5addf6f",
  "rooms": [
    {
      "authored": {
        "centre": [
          265.0,
          -82.0
        ],
        "frame": "space:the-old-castle-s-tower",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          265.0,
          -82.0,
          0.912869572639465
        ]
      },
      "key": "mume:15499915",
      "map_id": "5047",
      "mmapper_cell": [
        265,
        -82,
        0
      ],
      "name": "Castle Yard"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Partly done: the whole castle is one instance (spec hand_20261114_ruined_castles.json, space:the-old-castle-of-the-lone-lands, 19 rooms incl. the yard 5047, the walls 5046 up from it, the tower 5045; see MAPEDIT.685). Left: the ruined Numenorean look (rubble, castle walls, battlements, a better stair or ladder up) needs the ruin kit: rows `module:numenorean-wall-ruined-run`, `module:numenorean-stair-flight-ruined`, `building:numenorean-fort-ruined` and the new `module:numenorean-battlement-ruined`; a stair-up piece for a yard-to-walls way is a code rule too (the up exit draws as a ladder today). After the apply, add an instances_hand row for the new space (type fort, culture dunedain, state ruined, recipe walled, entrance 5049 south kind gate leaf grate: the shattered portcullis 5049 and the half-open rusty iron gate 5048); it could not go in before the space exists (hand_problems). Visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/instances_hand.json row space:the-old-castle-of-the-lone-lands: type fort, culture dunedain, state ruined, recipe walled, its way in the gate from Before the Castle Gate 5049 south (set in the wall, an iron grate leaf). Left 2026-11-19: needs models/code (as the 11-14 outcome): the ruined Numenorean wall, stair and battlement kit rows and a stair (not a ladder) for the yard's way up (FEAT.272). Undo: drop the row. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Just created a dup ticket

Capture rooms: 5047

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> ruin kit and rubble missing; up exit still a plain orange ramp, not a ruined Numenorean stair

Look at: 5047 side view of walls and stair

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.683/5047-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.683/5047-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.683/5047-close.png

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Re-check after the import fault (fixed 0c5f65b37/01119a58d): the fault was not the cause; 5047 is drawn as the castle's instance, which never uses the Old Castle gem's outside parts. Still no rubble and no ruined Numenorean walls: low boulder walls and clean cobbles; the up exit is a bright orange ornate wooden stair, not a ruined stone stair. Also: an intact roofed hall to the south and a fountain read as a living town, not a ruin; a see-through ghost walled box east of the yard.

Look at: 5047 play-north/up/close: the orange stair (up), the missing ruin kit and rubble; play-south: the roofed hall and the fountain; east of the yard: the translucent walled box

Pictures:
- <storage>/tmp/shots-1128e/MAPEDIT.683/5047-play-north.png
- <storage>/tmp/shots-1128e/MAPEDIT.683/5047-play-south.png
- <storage>/tmp/shots-1128e/MAPEDIT.683/5047-up.png
- <storage>/tmp/shots-1128e/MAPEDIT.683/5047-overview.png
- <storage>/tmp/shots-1128e/MAPEDIT.683/5047-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Model plan (2026-12-11)

- Thing: `building:old-castle-lone-lands-gem (installed and placed), building:numenorean-fort-ruined, module:numenorean-battlement-ruined; stair part is module:numenorean-stair-flight-ruined (requested)`
- Classification: READY
- Place: map room 5047 Castle Yard (the Old East Road; the castle is one instance, 19 rooms) and the walls above
- Culture: Dunedain / Numenorean (Cardolan, the Old Castle of the Lone-lands)
- Tone: ancient, ruined, rubble, grey, muted
- Existing models checked: assets.py find citadel, ruin: old-castle-lone-lands-gem installed and placed; the ruin kit rows are installed or modelled; the stair row requested
- Verdict: READY: the castle models exist and are placed; judge the look. The better stair up is the requested ruined stair flight (MAPEDIT.683 added to that row) plus a code rule.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Carried over from MAPEDIT.1111 (2026-12-21)

The user: "i bet all of this is a ruined numenor style. Is it?" and, 2026-12-01, "Still not numenorean".

## Map-edit package 2026-12-21

One part belongs to FIX.793; see its note of 2026-12-21.

## Session 2026-12-23

Yard 5047: ruin walls (hand line mapedit728-old-castle-ruin-walls), two rubble heaps (batch castle-temple) and the cracked stair up (MAPEDIT.729, stair_flight_weathered) are already in the baked data; the gate side 5047 north stays bare until 9a78ed4b4c (FIX.1548, on test/next-bake-1223) lands. Room above, On the Castle Walls 5046: all four closed sides drew hedge bushes (proven in side_pieces.bin). Now: ruined Numenorean battlement on the four edges, one rubble heap, closers off (spec mapedit-683-castle-walls). Branch claude/mapedit-683-b62a05 @ 641f8e43f1, not baked, no picture. Views: walls:5046:orbit:0:0.6:20, walls-north:5046:eyes:0, yard:5047:orbit:0:0.6:20.

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 054a0d5961, ruined parapet and rubble on the castle walls. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
