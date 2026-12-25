---
id: "MAPEDIT.1144"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f9208e0c5d477ccffb3bfbb43ca3d4bd"
requested_at: "2026-11-20T01:22:12Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 1ecb02742abb95c1 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1144 — north is still missing a wall

## Request and captured context

```json
{
  "context": {
    "current_room": "13235",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13235"
  },
  "created_at": "2026-11-20T01:22:12Z",
  "description": "north is still missing a wall",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f9208e0c5d477ccffb3bfbb43ca3d4bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          340.75,
          -185
        ],
        "frame": "space:dunlending-hut",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dunlending-hut",
        "position": [
          341,
          -185,
          0
        ]
      },
      "key": "mume:8935228",
      "map_id": "13235",
      "mmapper_cell": [
        341,
        -185,
        0
      ],
      "name": "Private Corral"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:22:17.686Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): a side or wall missing, a door or arch with no wall: the class is FIX.597; fixed with it.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o1144): 13235's north is the village palisade a unit or two out; the room's own north side is held `model` (the Dunland round house listed over 13235, drawn faded from inside), so no wall of the room stands there. Not fixed: the user's 764 (double palisade) argues against a second line; for the user. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Batch D4 2026-11-26: not fixed (stays open)

13235's north side is held `model` (side_small.under_model(): every side of a room the Dunland round house is listed over); the round house is
drawn smaller than its three rooms and does not reach 13235's north line, so nothing stands there but the palisade beyond. A fix needs the
model's drawn footprint in the bake (MapRoof.named_house_model() placement) or the earlier open question (MAPEDIT.764, no second line). Pictures (side-step preview, off screen): <storage>/tmp/d4/shots-after (arch); before: <storage>/tmp/d4/shots-before.

## Batch D4b 2026-11-26 (fix/batch-d): rule done, not staged

Decision 9: a building model's room's side is held `model` only where the model's drawn footprint (glTF bounds, MapRoof's fit, held to a kit house's
height) reaches the side within 1 unit (side_small.model_reach()); 6 sides map-wide change. 13235's north is no longer held: laid from its words,
which are the village palisade (closure none, open_by palisade), so the ring's palisade is now that side's own pieces (one palisade). The picture is
the same as D4's: the palisade a unit and a half beyond the corral's line, no wall on the line itself. The user's "north is still missing a wall" is
not shown fixed; if the corral (a stall "built" by the chieftain) should get the house's stone kit wall there, that is a new call for Fable/the user.  Pictures (edges+sides preview, off screen, arch): <storage>/tmp/d4b/shots (9697: <storage>/tmp/d4b/shots2; 11492, 101802: <storage>/tmp/d4b/extra); D4's: <storage>/tmp/d4/shots-after.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: FIX.597 (see the D4b note above: the palisade a unit beyond 13235's north line, no wall on the line).

Worker me-1201d, 2026-12-01: block B5: an INDOORS room's closed side (13235 north, no exit) is answered by the village palisade 1.5 units beyond its line (open_by palisade), not by a closer of its own; the user's ask (a wall on that line) is B5's rule "no exit -> one closer chosen from the room's own kind, on the room's line". No hand route (side lines are for outdoor sides only); left for the Caves session.

## Carried over from MAPEDIT.1145 (2026-12-21)

The user, 2026-11-20, from room 13233: "north west (two rooms to the north) is still missing a wall". Add a view from 13233.

## Map-edit package 2026-12-21

One part belongs to FIX.793; see its note of 2026-12-21.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
