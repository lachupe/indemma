---
id: "MAPEDIT.774"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0beec186343113b7ac2cc6d7019b8f29"
requested_at: "2026-11-14T23:42:15Z"
closed: "2026-12-12"
---

# MAPEDIT.774 — this room has to be one south, and my not be part of any miniature, Exit one up is a legendhome part

## Request and captured context

```json
{
  "context": {
    "current_room": "115621",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115621"
  },
  "created_at": "2026-11-14T23:42:15Z",
  "description": "this room has to be one south, and my not be part of any miniature, Exit one up is a legendhome part of legenhome U E",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0beec186343113b7ac2cc6d7019b8f29",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -25
        ],
        "frame": "space:hunter-s-guild",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          398,
          -26,
          -2
        ]
      },
      "key": "mume:14849802",
      "map_id": "115621",
      "mmapper_cell": [
        398,
        -25,
        0
      ],
      "name": "Hunter's Guild"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:42:21.195Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): Hunter's Guild 115621 stands one cell south (398,-27, east of The Courtyard 8010, its way west now meets) as a room of Rivendell; the rules' miniature space:hunter-s-guild is turned down and the rooms up (Magica's Relaxation Room 96871, gazebo 96872, balcony 96873, bedroom 96874) are the legend home space:magica-s-home, entered by the guild's way up; Paisa's Lodge 115014 stands under the guild (storey -3).
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop the guild's line, the `rejected` state of space:hunter-s-guild and the home. Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The room stands in place at full size beside the courtyard, with a ladder up (label: 2 storeys up), so the ask looks met; but a row of flat black slabs and dark pillars stands along the wall with the arch, like unlit boxes.

Look at: room 115621, MAPEDIT.774/115621-side-south.png and 115621-close.png

Pictures:
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.774/115621-play-south.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.774/115621-side-south.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.774/115621-up.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.774/115621-overview.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.774/115621-close.png

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The Hunter's Guild now stands full size in place, in the Courtyard's row (one south, no miniature), with a ladder for the way up. But its east side has no wall at all: the floor ends on bare grass. The pictures also do not show what the way up leads to (legend home not confirmed).

Look at: room 115621, east side (left edge in 115621-close.png and 115621-play-south.png); the ladder's target above

Pictures:
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.774/115621-play-south.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.774/115621-side-south.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.774/115621-up.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.774/115621-overview.png
- <storage>/ticket-shots/1116-m1115aw-b/MAPEDIT.774/115621-close.png

Capture rooms: 115621

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261115_rivendell.json; BUT stage_note: verification 2026-11-16: failed, see the recor
- the branch field was: mapedit/batch-1115@17695259f

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
