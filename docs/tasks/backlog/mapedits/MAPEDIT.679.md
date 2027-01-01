---
id: "MAPEDIT.679"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6afc40ed72da9911504e91a765376aa2"
requested_at: "2026-11-13T21:11:44Z"
verification: {"visual": "104163, 104164 and 104165 north show one unbroken hedge about nine feet high"}
topic_plan: "self"
fast_check: "test_side_pieces.py"
deep_check: "pictures of the three sides after the next bake"
landed: "ee1c8459eb92 2026-12-31"
landed_work: "e4ae573414b2"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "924a2ef7-288c-4b2a-aabd-e1d52d820fe5", "Mapedit and map fixes", "Mapedit orphans", "Mapedits", "mume-7c"]
review: {"reviewer": "a97c951517ec37e07", "model": "opus", "day": "2027-01-01", "sha": "f4a78ddde9e5", "verdict": "land", "check": ["test_side_pieces.py"], "source": "<storage>/topics/town-reports-1231/REVIEW-landed2.md", "landed": "ee1c8459eb92 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2027-01-01"
---

# MAPEDIT.679 — exit north is not blocked. brown fox cannot be missing, its a MOB

## Request and captured context

```json
{
  "context": {
    "current_room": "104164",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104164"
  },
  "created_at": "2026-11-13T21:11:44Z",
  "description": "exit north is not blocked. brown fox cannot be missing, its a MOB",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6afc40ed72da9911504e91a765376aa2",
  "rooms": [
    {
      "authored": {
        "centre": [
          225.0,
          -79.0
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
          225.0,
          -79.0,
          1.37780225276947
        ]
      },
      "key": "mume:10202008",
      "map_id": "104164",
      "mmapper_cell": [
        225,
        -79,
        0
      ],
      "name": "Trail along the Hedge"
    }
  ],
  "schema_version": 1
}
```

## Acceptance

- 104163, 104164 and 104165 north show one unbroken hedge from corner to corner, about nine feet over the trail's edge (words of 3410: "In places it looms as much as nine feet above the ground").
- No spot on those three sides looks walkable; the ways that exist stay open and other rooms' hedges keep their look, or are listed.

Capture rooms: 104163 104164 104165 3413

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-11-14 (FIX.498, branch fix/498-mobs-not-missing)

Partly fixed. The brown fox is a mob and no longer on the card's Missing line (FIX.498: 778 mob rows map-wide, 0 remain).
Left open: "exit north is not blocked". The heights give 104164's north side S (open, no cliff letter); the words put the
Great Hedge to the north, so what blocks the look is likely the hedge drawn across the way (side looks, FIX.496's area), not
this class.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open: block B4 (open-land sides with no exit that look walkable), for the Caves session. Correction of the note above: Trail along the Hedge 104164 has ways south, east and west only (map 2026-11-25); the user's "exit north is not blocked" reads as: north has no exit yet looks walkable, the Great Hedge the words name should close it. The fox half is done (FIX.498).

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.773 covers it; this place is in its note of 2026-12-21.

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: test_room_record.py, test_side_pieces.py
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e

## Handed to the coordinator 2026-12-27

Its work is on claude/mapedit-orphans-1227-abd506 at ba7ff617707a34f188d30e357562076b5b1240c7, sent with PLEASE LAND (message 898010e3ea45). No Fixes trailer; after landing, what the review record names as remaining is still open.

## Note 2026-12-30

Picture check 2026-12-30 (main 595e56391a, storage/topics/mapfix-1230/shots2/MAPEDIT.679): not fixed. The hedge north of 104164 covers only the western half of the side; the eastern half is an open grass bank one can see and walk over (104164-side-north.png, 104164-close.png). The fox half stays done.

## Note 2026-12-30

Round 2 at a01bfa1043 on mapedit/679-great-hedge-1230: tall pieces widened, corner steps closed, 104198 north a hedge by a hand line (found.json needs a refresh with the bake). Second review and landing gate running.

## Note 2026-12-30

Review round 2: complaint cured by the reviewer's own calculation (hedge tops at least 2.5 over the higher floor at 104163, 104164, 104165, nothing uncovered). Also changed, beyond the user's words: 104197, 104198, 104199 north and 4628 west (same hedge, same words). Correction: found.json does NOT need a refresh, found_fresh.check() passes on the branch. Pictures after the bake: 104163, 104164 (also from road 3409: gap at the foot), 104165, 104198, 104199 (bump of 4.19 at the corner), 4628.

## Independent review 2026-12-30 · ee1c8459eb92 · af0a74e76bfca1852

- reviewer: af0a74e76bfca1852
- model: opus
- day: 2026-12-30
- sha: ee1c8459eb92
- verdict: land
- check: test_side_pieces.py
- source: <storage>/topics/mapfix-1230/review-679-round2.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2027-01-01

104163 and 104198 looking north on 731735053e: one unbroken hedge from edge to edge, above eye level, no gap at the foot. Right. Left: 104164, 104199 (the corner) and 4628. (storage/topics/town-reports-1231/pics-main/hedge-104163.png, hedge-104198.png)

## Pictures of the other rooms, 2027-01-01

104164, 104199 north and 4628 west: the hedge stands unbroken, the corner at 104199 included. Passes. (storage/topics/town-reports-1231/pics-more/hedge-104164.png, hedge-104199.png, hedge-4628-west.png)

## Independent review 2027-01-01 · f4a78ddde9e5 · a97c951517ec37e07

- reviewer: a97c951517ec37e07
- model: opus
- day: 2027-01-01
- sha: f4a78ddde9e5
- verdict: land
- check: test_side_pieces.py
- source: <storage>/topics/town-reports-1231/REVIEW-landed2.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
