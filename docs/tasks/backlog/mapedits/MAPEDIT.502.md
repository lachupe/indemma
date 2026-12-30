---
id: "MAPEDIT.502"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "AGY mapedits+fixes"
request_id: "e58848d262e6dcb314b998df7999ddb6"
requested_at: "2026-11-07T17:38:26Z"
review: {"reviewer": "2e95ccff-51ec-40a7-bf52-032782e903d8", "model": "inherit", "day": "2026-12-27", "sha": "8db4b36ffd", "verdict": "land", "check": ["test_coarse_bodies.py"], "remaining": "post-bake visual check on 5370 (incl. stone pieces) and 5323", "source": "storage/reviews/FIX.1374-MAPEDIT.502-8db4b36ffd.md", "topic": {}, "recorded_by": "a9a91e17-df8f-46ad-abdc-539d15cf2989"}
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "AGY mapedits+fixes", "Mapedit orphans", "Mapedits", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
stage: "handed-over"
branch: "fix/1374-north-border-hills-1227@8db4b36ffd"
worktree: "mume3d-fix-1374"
stage_note: "Landing gate passed; needs bake steps 5, 7, 7c, 7s, 8f"
assignment: {"session": "a9a91e17-df8f-46ad-abdc-539d15cf2989", "name": "AGY mapedits+fixes", "machine": "archalpha", "worktree": "mume3d-fix-1374", "branch": "fix/1374-north-border-hills-1227@8db4b36ffd", "started": "2026-12-27T09:50:34Z"}
---

# MAPEDIT.502 — the hill here, to the north. They look real strange with this stone pieces, which look like they wer

## Request and captured context

```json
{
  "context": {
    "current_room": "5370",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5370"
  },
  "created_at": "2026-11-07T17:38:26Z",
  "description": "the hill here, to the north. They look real strange with this stone pieces, which look like they were molded. And worst thing is - the hills fit the map, they twist following the norther endge, but they stand about one or two rooms too far to the north. Why?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e58848d262e6dcb314b998df7999ddb6",
  "rooms": [
    {
      "authored": {
        "centre": [
          272.0,
          -74.0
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
          272.0,
          -74.0,
          0.863408625125885
        ]
      },
      "key": "mume:28081",
      "map_id": "5370",
      "mmapper_cell": [
        272,
        -74,
        0
      ],
      "name": "Abandoned Farm"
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

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Looked (main 6ff034652; picture t502-5370.png, fine grid): the hills north of Abandoned Farm 5370 are the land beyond the map's last rooms (no rooms in the two rows north; land 15-18 there against the farm's 3.9), i.e. the relief prior's border land, and the "molded" stones are flat-topped rock blocks standing proud on that hill's crest. Not the height stage's bump: the border land's place comes from the prior, the blocks from the rock dressing. Not fixed here (dressing / border land; same look as MAPEDIT.505's hill).

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open: block B7 (land heights; the prior relief's border land, cf. FIX.607), for the Caves session. The hills north of Abandoned Farm 5370 stand beyond the map's last rooms (no room in the two rows north), so no hand height statement can pull them south; the "molded" blocks are the rock dressing on that crest.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1374 (The hills beyond the map's north edge are flat plates, two to three cells away from the last rooms), and this ticket waits for it.

## 2026-12-27

Released: waits on FIX.1374 (a land-stage change that needs a bake to judge). No work on it survives on any branch; the diagnosis of 2026-12-23 in FIX.1374 stands.

## Independent review 2026-12-27 · a3a60e509e · 2e95ccff-51ec-40a7-bf52-032782e903d8

- reviewer: 2e95ccff-51ec-40a7-bf52-032782e903d8
- model: inherit
- day: 2026-12-27
- sha: a3a60e509e
- verdict: land
- check: test_coarse_bodies.py
- remaining: post-bake visual check on 5370 (incl. stone pieces) and 5323
- source: storage/reviews/FIX.1374-MAPEDIT.502-a3a60e509e.md
- recorded_by: unregistered

## Independent review 2026-12-27 · 8db4b36ffd · 2e95ccff-51ec-40a7-bf52-032782e903d8

- reviewer: 2e95ccff-51ec-40a7-bf52-032782e903d8
- model: inherit
- day: 2026-12-27
- sha: 8db4b36ffd
- verdict: land
- check: test_coarse_bodies.py
- remaining: post-bake visual check on 5370 (incl. stone pieces) and 5323
- source: storage/reviews/FIX.1374-MAPEDIT.502-8db4b36ffd.md
- recorded_by: a9a91e17-df8f-46ad-abdc-539d15cf2989

## Note 2026-12-30

Picture check 2026-12-30 (main 595e56391a, storage/topics/mapfix-1230/shots2/MAPEDIT.502): half fixed. The hill now rises directly north of 5370 and no longer stands one or two rooms away (FIX.1374). Not fixed: the stone pieces still look molded; a smooth grey block with square sides stands on the slope with its foot off the ground (5370-side-north.png), and a row of the same flat-topped blocks lies on the crest (5370-overview.png).
