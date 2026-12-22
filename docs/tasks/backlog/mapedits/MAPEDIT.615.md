---
id: "MAPEDIT.615"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2a8a80e34f8963b4816baa5dde3a30ab"
requested_at: "2026-11-13T19:21:02Z"
closed: "2026-11-28"
---

# MAPEDIT.615 — something is totally off in the way this miniature is drawn - north is covered by a wall, but there 

## Request and captured context

```json
{
  "context": {
    "current_room": "3952",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3952"
  },
  "created_at": "2026-11-13T19:21:02Z",
  "description": "something is totally off in the way this miniature is drawn - north is covered by a wall, but there is all 4 exits open",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2a8a80e34f8963b4816baa5dde3a30ab",
  "rooms": [
    {
      "authored": {
        "centre": [
          208.0,
          -7.0
        ],
        "frame": "space:a-space-in-fornost-1",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          216.0,
          -27.0,
          2.51189136505127
        ]
      },
      "key": "mume:4279330",
      "map_id": "3952",
      "mmapper_cell": [
        208,
        -7,
        0
      ],
      "name": "Ruined King's Road"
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

## Triage 2026-11-14 (arch)

Put back (code). Ruined King's Road 3952 is one of 52 rooms of the arrow census miniature A077 (space:a-space-in-fornost-1, drawn at 0.09 in one cell, tools/place_by_hand/arrows.json, a shared file); a wall drawn on its north side while all four exits are open is the miniature's side drawing at that scale, a renderer bug; no FIX covers it yet (it is the opposite of FIX.496: a side drawn closed where the room has an exit). A new FIX ticket is proposed in the batch report. Whether those 52 rooms should stay a miniature at all is a layout question for a later batch.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o615): the miniature A077 at 0.09 scale; no wall across its open exits seen at play zoom. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> the rock-spike wall is gone, but the north of 3952 is now lined by a row of bushes with wattle fence runs behind; from the pictures it is not clear that the north way (all 4 exits open) is a walkable opening rather than a new closure

Look at: room 3952 (Fornost), the north side from inside at player height: is there a clear opening through the bush row and wattle fence where the north exit runs

Pictures:
- <storage>/ticket-shots/2026-11-26-1711/MAPEDIT.615/3952-play-north.png
- <storage>/ticket-shots/2026-11-26-1711/MAPEDIT.615/3952-side-north.png
- <storage>/ticket-shots/2026-11-26-1711/MAPEDIT.615/3952-overview.png
- <storage>/ticket-shots/2026-11-26-1711/MAPEDIT.615/3952-close.png

## Handoff 2026-11-26 (batch H worker, ride-along; left open: bigger than a ride-along)

Picture (sides preview of fix/batch-h, eyes at 3952 looking north): storage/tmp/h3-final/3952-eyes0.png: the north of 3952 is still a
bush row with a wattle fence behind, the same as the verifier's 3952-side-north.

Why it is closed: not the clear-way rule. The edge 3952:north|3953:south is an open exit with nothing on its line (edges.json `open`, "exit
with nothing on the line"), so it has no side record and no way (corridor) the side pass keeps clear. What stands on its line belongs to OTHER
sides of the miniature A077 (0.091 of a cell), laid far past their own stretch (side_pieces.bin of main, read with
tools/place_walls_census.read_pieces()):
- `3983:south|` (Forest outside the Breach in the Wall, a void side four rooms west): its thickets and fence run 8.05 units along y = -435.78
  (x 3449.47 to 3457.51) where its own side is 1.46 long (3449.46 to 3450.91); the run crosses 3958, ..., 3953|3952 (the fence on the
  exit) and 3948|3949;
- `3973:east|` 14.3 units long (its side 2.9) and `3963:east|` 12 units (its side 2.9) the same way.
So a small room's side (bake/side_small.lay(): virtual(), in_units(), shrink()) lays its course along a run several cells long instead of its
own stretch (cb.stretch_of()), across other rooms' sides and their open exits.

Next action: in the side pass, print g.L, scale_of() and the composed record's run for `3983:south|`; find why its pieces reach 5.5 times its
stretch; fix in side_small (a side's pieces on its own stretch only) and add a map-wide detector: no piece of a side farther along than its
stretch's ends (plus its band), ratchet to 0. Proposed as its own FIX (a class of bug across the miniatures), this ticket closing with it.
Stage: fixing (unchanged).

## Handoff 2026-11-26 (batch F worker, F1): closes with FIX.666

Fixed by FIX.666 (068f6d60a on fix/batch-f): the bush row and wattle fence across 3952's north were other sides' courses of A077 laid past
their own stretch (side_small.in_units() divided the record's lengths by the scale). Picture (off-screen sides preview of fix/batch-f, eyes at
3952 looking north): storage/tmp/batchf/F1/3952-eyes0.png: a clear paved way north, no bushes or fence on the exit; the miniature's courses
still drawn on their own sides (3952-play.png, 3983-*.png). Next action: the coordinator's gate, then the user's look at 3952.

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> at eye level north of 3952 the flagstone way is open now (no bush row or wattle), but from above the miniature still has a dark wall line running down the middle of the paved road south of the 'Fornost' label, a short wall stub reaching from the east into the road at the label, and a bush row crossing the east half of the flagstones north of it; the user asked for all four exits open, and the earlier failure was courses across the way

Look at: room 3952, 3952-close.png (enlarge 300..1000 x 150..800): the wall line down the road's middle, the wall stub at the label's east, the hedge across the flagstones; check 3952's west and east and that north is clear from above too

Pictures:
- <storage>/ticket-shots/2026-11-26-2345/MAPEDIT.615/3952-play-north.png
- <storage>/ticket-shots/2026-11-26-2345/MAPEDIT.615/3952-side-north.png
- <storage>/ticket-shots/2026-11-26-2345/MAPEDIT.615/3952-overview.png
- <storage>/ticket-shots/2026-11-26-2345/MAPEDIT.615/3952-close.png

Capture rooms: 3952

## Acceptance 2026-11-28: done

The user's words (tools/accept.py, 2026-11-28-1321.json):

> Will be covered by upcoming change
