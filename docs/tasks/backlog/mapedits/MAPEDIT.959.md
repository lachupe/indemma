---
id: "MAPEDIT.959"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "92042334837aa0e0d124df6e6c7a2953"
requested_at: "2026-11-17T21:33:12Z"
landed: "24a42130bf01 2026-12-26"
landed_work: "36b4fce75651"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "Mapedits 1226", "Open mapedit tickets"]
review: {"reviewer": "landed-reviewer-1227", "model": "opus", "day": "2026-12-27", "sha": "36b4fce756", "verdict": "land", "check": ["test_mouth_land.py"], "source": "<storage>/topics/mapedits-1226/review-landed-1227.md", "landed": "24a42130bf01 2026-12-26", "topic": {}, "recorded_by": "0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe"}
closed: "2026-12-27"
---

# MAPEDIT.959 — this room has mountain spike to the north. remove it. it even covers the exit n

## Request and captured context

```json
{
  "context": {
    "current_room": "111644",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111644"
  },
  "created_at": "2026-11-17T21:33:12Z",
  "description": "this room has mountain spike to the north. remove it. it even covers the exit n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "92042334837aa0e0d124df6e6c7a2953",
  "rooms": [
    {
      "authored": {
        "centre": [
          581,
          -76
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          581,
          -76,
          2.09324049949646
        ]
      },
      "key": "mume:5778698",
      "map_id": "111644",
      "mmapper_cell": [
        581,
        -76,
        0
      ],
      "name": "Musky Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:33:16.460Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Cause (probe tools/land_features.py --rooms=111644 on main 6ff034652): the catalogue's cliff north of Musky Forest 111644 ("The cliff to the north of the forest is rising almost vertically up", 9.6) lies on a walked side (the way north into the Hideous Den's cave), so bake/land_features.py drew it as a `flank`: rock shoulders either side of the walk at full height. The cell north is the Wooded Gully 116013, about 6 UNDER the room, so the shoulders stood as a lone spike (14.6 against the floor 9.6, in the room's own north band) by the cave mouth. Of the map's 140 flanks only this one faces a cell that much lower (13 face one more than 1 lower, the rest 1.5-8 on mountainsides), so no rule: a hand suppression. Fix (branch fix/ground-bumps): data/world/features_hand.json suppresses mume:5778698 cliff/north; data/world/features.json.gz carries it for this room only (the catalogue was not regenerated: a fresh run differs in about 2000 rooms, mostly prop_drawn, a separate refresh). The cave mouth and the secret exit stay. Shows after the landing bake (planes). Undo: drop the entry and restore the room's line. Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The mountain spike is still there: a big grey rock pyramid fills the north side of 111644 and covers the north exit.

Look at: 111644-side-north, 111644-close

Pictures:
- <storage>/tmp/shots-ef78-b4/MAPEDIT.959/111644-play-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.959/111644-side-north.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.959/111644-overview.png
- <storage>/tmp/shots-ef78-b4/MAPEDIT.959/111644-close.png

## fix/bumps-2 2026-11-22 (after the verifier's fail on ef78fe98e)

Cause of the fail (as far as found without a bake): the spike is land, a two-point peak at 14.0-14.5 over the floor 9.6, 2 points inside the north side at its middle (fine points j 2058, i 7531-7532): exactly where the Hideous Den's cave door stands (world.json doors: space:hideous-den, 111644 north, at 581,-75.5). Its numbers did not change between the bakes before and after the catalogue flank was suppressed (flanks 140 -> 139 in the landed bake), so the flank was not it. The mouth is unlaid (data/world/mouth_seats.json: "raised alone on flat land", the cell north being the Wooded Gully 116013, about 6 lower), and the door threshold (bake/doors.py hold(): at the floor within 6.5 units in) did not hold that spot. Which pass raises the two points was not found offline. Fix tried on fix/bumps-2: data/overlays/layout_hand.json space:hideous-den portal mume:5778698 north look none (a hidden way, DOOR HIDDEN "branches", draws no model, as MAPEDIT.694), which takes the door and its mouth works away at this side. NOT proven: an off-screen capture of the branch (../storage/ground-bumps/b2/b2-959-play.png on arch) still draws the spike, as it must: the land is the shipped bake's; it needs the found refresh and the landing bake (or a preview bake) to show. If it stays, the next step is a preview bake with stage snapshots (bake/stage_bisect.py) round 111644. Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: a big grey rock pyramid still stands at the north side and a dark rock overhang covers the way north.

Look at: 111644-close (top right), 111644-side-north

Pictures:
- <storage>/tmp/shots-4b17-b4/MAPEDIT.959/111644-play-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.959/111644-side-north.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.959/111644-overview.png
- <storage>/tmp/shots-4b17-b4/MAPEDIT.959/111644-close.png
## fix/bumps-3 2026-11-22 (after the verifier's fail on 4b17906d8)

Checked the 4b17 bake: the look-none line of fix/bumps-2 did not reach found.json (space:hideous-den has no portals there); the door is still listed and the land identical. The spike is land made in 07-planes.tiles (release snapshots: 06-write max 10.0, after the tiles 14.5 at fine j 2058, i 7531-7533), in the gap between the Hideous Den door's held band (rows 2055-2057) and 111644's stand area (from 2059), on the north side that the gully's canyon wall owns: 116013 Wooded Gully is a one-room canyon body (land_trench member, depth 5.98, wall s; landform_field.canyon_pairs 111644|116013). Fix (fix/bumps-3): land_hand.json not_canyon NC.2 (116013), the same hand exception as NC.1; the side keeps the words' cliff as a plain face. The bumps-2 look-none line is taken out again (not the cause, and not carried by the found refresh). Shows after the landing bake. Not proven before it (a tile solve is not run offline). Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: a big rock spike still stands just north of 111644 and fills the side-north view over the way north.

Look at: 111644-close, 111644-side-north

Pictures:
- <storage>/ticket-shots/s1122i-b/MAPEDIT.959/111644-play-north.png
- <storage>/ticket-shots/s1122i-b/MAPEDIT.959/111644-side-north.png
- <storage>/ticket-shots/s1122i-b/MAPEDIT.959/111644-overview.png
- <storage>/ticket-shots/s1122i-b/MAPEDIT.959/111644-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/bumps-3 gone (2026-12-01); back to the open pool.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.798 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Looked into today; it waits on FIX.798: it does not cover this place yet. NOT fixed: land 15.36 at (581,-75.75) before the north door, floor 10.47 (+4.9)

## Cause and fix 2026-12-26

Not fixed by FIX.798: on the bake of 12-25 two points 4.4 and 4.9 over the floor stood in the north doorway of 111644, 5 units inside the side. The mouth stage cleared only MOUTH_IN = 2 units inside the side, so the room's own cliff face further in stayed. mapedit/1226-unblocked clears the opening's width up to the room's stand area. Replayed over the 317 mouths on the shipped land: no seat moves; 111644 N, 7436 S, 8859 S and 13815 N lose a bar; 585 W and 8640 N gain 1-2 raised points from the wider window; 8699 N is refused as the shipped bake already has it. View after the bake: 111644:side:north. The rock 7 units east of the middle is the wall down to 111584, 3 lower; look at it in the same picture.

## Independent review 2026-12-26 · 342e1adba7 · mouth-bar-reviewer-1226

- reviewer: mouth-bar-reviewer-1226
- model: opus
- day: 2026-12-26
- sha: 342e1adba7
- verdict: land
- check: test_mouth_land.py
- remaining: bake; picture 111644 north
- source: <storage>/topics/mapedits-1226/review-959.md
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe

## Picture 2026-12-27

Seen on main 7f21d64c93, rented run main-1226-235323-2308803, pictures <storage>/ticket-shots/mapedits-1227/: gate-959.png, gate-959-in.png: no spike north of 111644; the rock wall stands with its opening behind the branches in the middle, nothing covers the exit north.

## Independent review 2026-12-27 · 36b4fce756 · landed-reviewer-1227

- reviewer: landed-reviewer-1227
- model: opus
- day: 2026-12-27
- sha: 36b4fce756
- verdict: land
- check: test_mouth_land.py
- source: <storage>/topics/mapedits-1226/review-landed-1227.md
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe
