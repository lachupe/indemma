---
id: "MAPEDIT.1152"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "AGY mapedits+fixes"
request_id: "a32f5afb78dc10a483eb51e7e1c6d249"
requested_at: "2026-11-20T22:50:00Z"
covered_by: "FIX.798"
landed: "369596246582 2026-12-21"
review: {"reviewer": "6320f229-af25-440d-b993-0a783f7d05d5", "model": "inherit", "day": "2026-12-27", "sha": "b168fe3453", "verdict": "land", "check": ["test_patch_land_join.py", "test_join_case_capture.py", "test_water_bake.py", "test_world_io.py"], "remaining": "28 SW points after banks+backs (behind 757 and 265 R1 bank); no synthetic end-to-end join_tiles() WorldFolder test; post-bake visual check on 17535 (ticket stays open under Root:)", "source": "MAPEDIT.1152 independent re-review subagent 6320f229-af25-440d-b993-0a783f7d05d5 (2026-12-27)", "topic": {}, "recorded_by": "a9a91e17-df8f-46ad-abdc-539d15cf2989"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "AGY mapedits+fixes", "Tickets Verification", "a9a91e17-df8f-46ad-abdc-539d15cf2989", "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "mapedit refix 1227"]
stage: "handed-over"
branch: "mapedit/1152-patch-join-1227@b168fe3453"
worktree: "mume3d-mapedit-1152"
stage_note: "Landing gate passed; needs bake step 5"
assignment: {"session": "a9a91e17-df8f-46ad-abdc-539d15cf2989", "name": "AGY mapedits+fixes", "machine": "archalpha", "worktree": "mume3d-mapedit-1152", "branch": "mapedit/1152-patch-join-1227@b168fe3453", "started": "2026-12-27T10:04:23Z"}
---

# MAPEDIT.1152 — why is this a hill?

## Request and captured context

```json
{
  "context": {
    "current_room": "17535",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17535"
  },
  "created_at": "2026-11-20T22:50:00Z",
  "description": "why is this a hill?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a32f5afb78dc10a483eb51e7e1c6d249",
  "rooms": [
    {
      "authored": {
        "centre": [
          41,
          -39
        ],
        "frame": "space:dense-forest",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          37,
          -46,
          8.77717399597168
        ]
      },
      "key": "local:9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83:17535",
      "map_id": "17535",
      "mmapper_cell": [
        41,
        -39,
        0
      ],
      "name": "Dense Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a89befff",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T22:50:06.104Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: C. Land that should not be there (route: with MAPEDIT.1149, the hill at the guard tower)
Note: a forest room reads as a hill, two cells from the tower

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Broken, added new ticket with a screenshot

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 17535 "Dense Forest" (the Lhun Valley, FOREST, data/map/rooms/017.txt, key mume:13019854); its words describe a flat tangled forest, no hill.
- data/overlays/found.json space:dense-forest: 5 rooms, family patch, flag maze, "drawn apart from its parent (0 of 5 rooms beside it)", so its ground is the patch's own and may sit raised or lowered against the land round it.
- No height or hill record exists for the room (no hand line; relief.json has no entry). I could not establish the cause from data and no picture is kept.

### Remaining task

Capture 17535 and its patch; if the patch stands as a hill, set the patch ground level to its parent land (frame ground) so a forest reads as a forest.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: room 17535 is still an elevated rocky, tree-covered hill/mound ringed by lower water channels with steep drops; the player still stands on raised ground above the water (17535-close, 17535-play-north, 17535-play-south)

Look at: room 17535, the raised mound under the player and its drops to the water (17535-close and 17535-play-north)

Pictures:
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1152/17535-play-north.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1152/17535-play-south.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1152/17535-overview.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1152/17535-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked twice (reviewer and verification session) on main 8cbc59f499. Already right: the tall cone of the request picture (keep/finds/request-pictures/24b24c2dc5d4089ca4e844d4e175b243.webp) is gone. The five patch rooms 17534-17538 now all bake at 31.85, level with the land round them (FIX.798 step 4, landed 369596246582), and the room's own floor is a level clearing in dense trees (17535-close centre). Still wrong: hill shapes stand right at the room. A pale domed mound with contour bands rises at its east/south-east edge (17535-play-north right of the player), and a grey hump rises at its south-west (17535-close lower left, 17535-play-north lower left), so the forest still reads as sitting among hills. Look at: the frame/fill land round space:dense-forest (the patch drawn apart from its parent, found.json). The domes are not room floors, since all patch rooms are 31.85. The cliffs down to the water north and south are the river's canyon and were there before. To be exact: room 17535 itself is level with the land now; what is left is the shapes beside it.

## Refix 2026-12-24 (refix-g)

No data change. Cause, measured on the baked fine height grid: the floors of 17534-17538 are 32, but the corners of the plus-shaped patch (between the arms, under no room) stand at about 35 (NE), 35-38 (SE), 37-39 (NW) and 36 (SW/W), 2-6 units from a 5 unit room; these are the domes, left over land that no room owns. No hand layer lowers roomless land (summits only raise, height statements act on rooms; raising the patch would rebuild the hill). Proposed fix, owner surface: a bake rule that caps land inside a patch miniature's footprint box plus a margin at the patch level, leaving the canyon alone. Needs a bake to verify, so not made. A picture must show (17535 play north and south) flat ground to the east/south-east and south-west of the player.

## Note 2026-12-24

Rule refix 2026-12-24, branch mapedit/1152-rule-refix-1224 @ 557ccbd3b8, pushed, not landed. Cause checked on the baked grid: roomless land in the corners of the patch's cell (up to 39.4) over floors 31.86; the planes stage writes that grid last, so a surface bake rule would have been overwritten. Change: bake/planes/patch_cap.py, run after the join and before the contract: patch miniature, one footprint cell, all rooms level land rooms, land over 4 above the floor within 8 fine points: eased to floor+1 at the cores, unchanged at 8; only lowers, no core moves. Reach by an offline copy of the formula on today's grid: 5 places qualify, only space:dense-forest has a mound and changes (97 points, at most about 4.6 down). The threshold of 4 keeps the other four as they are (their rises are 3.6 at most). UNRUN: tests/test_patch_cap.py, tests/test_bake_folders.py, gate, bake, screenshots; effect on cliff edges (cuts.bin) near the patch unchecked. A picture must show (17535 play north and south, 17535 close) level or gently sloping ground east/south-east and south-west of the player, no dome or hump with contour bands; canyon and river unchanged.

## Independent review 2026-12-25 · 557ccbd3b8 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 557ccbd3b8
- verdict: hold
- remaining: SW hill shape unchanged
- source: <storage>/verify-queue/review-mapedit-1225.md
- holders: verify-reviewer-1225
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-27 · a1ea3fc30b · refix-reviewer-1227

- reviewer: refix-reviewer-1227
- model: opus
- day: 2026-12-27
- sha: a1ea3fc30b
- verdict: hold
- check: test_patch_cap.py
- remaining: south-west: 48 loose land points still over patch level+4; lowering land in a late pass breaks bake rule 5.10, the fix belongs in the join
- source: <storage>/verify-queue/refix-1227/review-opus-1227.md
- holders: verify-reviewer-1225, refix-reviewer-1227
- recorded_by: e01a0d35-53a7-47bd-8a75-b9555a131ccf

## Note 2026-12-27

2026-12-27: re-fix held by the review, not handed over. Work kept on branch claude/mapedit-1152-patch-cap-1227 (a1ea3fc30b). East and north mounds drop in an offline run (39.4 and 37.9 to 32.9); south-west loose land is still high. The fix belongs in the pass that joins the land (bake rule 5.10), not in a later one.

## Independent review 2026-12-27 · 1c2e3a5b5f · 6320f229-af25-440d-b993-0a783f7d05d5

- reviewer: 6320f229-af25-440d-b993-0a783f7d05d5
- model: inherit
- day: 2026-12-27
- sha: 1c2e3a5b5f
- verdict: land
- check: test_patch_land_join.py, test_join_case_capture.py, test_water_bake.py, test_world_io.py
- remaining: 28 SW points after banks+backs (behind 757 and 265 R1 bank); no synthetic end-to-end join_tiles() WorldFolder test; post-bake visual check on 17535 (ticket stays open under Root:)
- source: MAPEDIT.1152 independent re-review subagent 6320f229-af25-440d-b993-0a783f7d05d5 (2026-12-27)
- held_by: verify-reviewer-1225, refix-reviewer-1227
- answers: Replaced the late pass (a1ea3fc30b) with dry loose-land easing directly inside planes_join.join_tiles() before closed_side_banks/banks/water_verdict (bake rule 5.10), passing spaces via join_args() and writing through land_mask.write(). SW corner eases 36.28->32.87 and 35.91->33.17; SW(1820..32,3168..80) >level+4 drops 35->24 (28 after banks+backs); R1 bank_faults 11->11, R6 bank 350->350 (266 south 0.25->0.0), back 8->0.
- recorded_by: unregistered

## Note 2026-12-27

Bake-rules part 8 summary for mapedit/1152-patch-join-1227 @ 1c2e3a5b5f: MAPEDIT.1152: ease loose land round a flat patch miniature inside the join Loose land round single-cell flat patch miniatures kept high tile values and received closed-side bank mounds from neighbouring water (room 266 south picking up room 265's 36.0 water level). Ease that dry loose land directly inside planes_join.join_tiles() before closed_side_banks, banks, and water_verdict.write, writing through land_mask.write() with floor/ceiling bounds, using 8-connected free-land Dijkstra that blocks diagonal corner leaks so it never tunnels through higher rooms like 757 or across water. Pass spaces through join_args() for replay isolation, keep dry patch_keep out of closed_side_banks(held=...) via a dedicated keep= mask so away() never treats dry land as water, align both bank_backs.raise_backs calls with keep=, and leave banks.settle unblocked so R1 holds. Offline read-only counts on space:dense-forest (Lhun Valley): 112 dry loose points eased, 0 wet points, 0 raised, room 757 and 17535 untouched, (1819..1821,3169) untouched at [37.47,37.47,37.47]; R1 bank_faults 11->11; R6 closed_faults bank 350->350 (only 266 south 0.25->0.0), back 8->0 (20 pts across 8 sides backed); free>level+4 cell 7->0 (1 after banks+backs at (1818,3176)=36.16 beside 265 water), cell+4 30->0 (13 after banks+backs along 265 bank), cell+8 84->44 (63 after banks+backs), SW(1820..32,3168..80) 35->24 (28 after banks+backs). The other 4 qualifying flat patches move 0 points. Steps woken: 5 and downstream readers of height_fine/height/water (6e, 6w, 7p, 7c, 7y, 7s, 7sy, 8s, 8, 8p, 8o, 8i, 8y, 8g, 8f, 8t, 9, 10, 11). Outputs equal: all room cores, all wet beds, all 4 other flat patches, R1 bank_faults (11), room floors, all tiles/join bands outside space:dense-forest, and all other closed sides. Outputs changed: space:dense-forest dry loose apron (112 pts eased; NW/NE/SE/SW corner mounds down), 266 south bank share (0.25->0.0, already <0.8). Root: MAPEDIT.1152 Changelog: The ground round the Dense Forest patch in the Lhun Valley no longer stands over it as mounds.

## Independent review 2026-12-27 · b168fe3453 · 6320f229-af25-440d-b993-0a783f7d05d5

- reviewer: 6320f229-af25-440d-b993-0a783f7d05d5
- model: inherit
- day: 2026-12-27
- sha: b168fe3453
- verdict: land
- check: test_patch_land_join.py, test_join_case_capture.py, test_water_bake.py, test_world_io.py
- remaining: 28 SW points after banks+backs (behind 757 and 265 R1 bank); no synthetic end-to-end join_tiles() WorldFolder test; post-bake visual check on 17535 (ticket stays open under Root:)
- source: MAPEDIT.1152 independent re-review subagent 6320f229-af25-440d-b993-0a783f7d05d5 (2026-12-27)
- recorded_by: a9a91e17-df8f-46ad-abdc-539d15cf2989

## Note 2026-12-30

Picture check 2026-12-30 (main 595e56391a, storage/topics/mapfix-1230/shots2/MAPEDIT.1152): mostly fixed, not closed. The floor of 17535 is flat and level with the land south and east of it (17535-low-south.png, 17535-low-east.png). Left: a bare pale bank still stands higher than a man right behind the trees on the west side (17535-side-west.png, 17535-close.png), which fits the 28 high land points the review named as remaining in the south-west.
