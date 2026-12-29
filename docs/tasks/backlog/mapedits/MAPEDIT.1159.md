---
id: "MAPEDIT.1159"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d319c3c8cbf85d4a4156c9104a3825a1"
requested_at: "2026-11-23T00:13:31Z"
covered_by: "FIX.798"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "98eadd96-ad25-5797-8023-ee0843e66119", "AGY mapedits+fixes", "Ten map edits 1227", "Tickets Verification", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
landed: "83d2c19d1a09 2026-12-29"
landed_work: "0443c7f06cf0"
review: {"reviewer": "independent Sonnet review 1580 and 1159", "model": "claude-sonnet-5-5", "day": "2026-12-28", "sha": "83d2c19d1a09", "verdict": "land", "check": ["test_summit_land.py"], "remaining": "pictures after the bake: 112047 east and south-east, 16333, 18523, 119105, 16513, lakes at 8248 and 8260", "source": "<storage>/mapedits-1227/ten/review-1159.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80", "landed": "83d2c19d1a09 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1159 — room name say this is a peak, forested. I see none of this

## Request and captured context

```json
{
  "context": {
    "current_room": "112047",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112047"
  },
  "created_at": "2026-11-23T00:13:31Z",
  "description": "room name say this is a peak, forested. I see none of this",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d319c3c8cbf85d4a4156c9104a3825a1",
  "rooms": [
    {
      "authored": {
        "centre": [
          602,
          -67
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
          602,
          -67,
          4.87432050704956
        ]
      },
      "key": "fp:1591df9b2338",
      "map_id": "112047",
      "mmapper_cell": [
        602,
        -67,
        0
      ],
      "name": "Forested Mountain Peak"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-23T00:13:37.097Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: A. Emyn-nu-Fuin land and layout (route: the Emyn session, on top of MAPEDIT.1148)
Note: land reading: a forested peak

## Outcome (2026-11-23)

Branch mapedit/emyn-terrain: 112047 at 28.8, now the local top over 112044 (26.8), 112089 and 112090. Undo: delete its height statement.

Not staged (2026-11-30 laptop batch, mapedit/ridges-hills-1130): the height part is already on main (HS.756, held in the bake of 2026-11-29: 112047 at 28.8, the local top over 112044 at 24.0). "Forested" is not met: the room is MOUNTAINS, its cover reads bare rock with bushes and no tree stands on it; there is no hand layer for trees on a room, so standing trees on a mountain peak need the vegetation track (a rule or a hand-trees lever), not a map edit. Left open.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still, none of this. No forest. equal to the rooms 1n and 1w in height

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the peak's own ground is still bare grey rock and gravel with only small bushes; forest appears only around the outer edges and in neighbouring rooms, not on room 112047, so the forested peak is not met

Look at: room 112047, the peak's own ground from inside at eye height (112047-side-north, 112047-side-west, 112047-close)

Pictures:
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1159/112047-play-north.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1159/112047-play-west.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1159/112047-side-north.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1159/112047-side-west.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1159/112047-overview.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1159/112047-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked twice (reviewer and verification session) on main 8cbc59f499. Already right: by numbers 112047 is now the local top (heights.json floor 31.19 over 112090 west 29.69, 112089 north 27.31, 112044 25.72; summit_solve met). Pines and broadleaf trees now stand on its west and south edges (112047-close left and bottom right, 112047-side-west). Still wrong: the middle of the room is a bare grey rock clearing with one bush (112047-close). It does not read as a peak. The great rock ridge just east stands higher (112047-play-north right half), and from inside the ground rises ahead to the north (112047-side-north), so the user's 'equal to 1n and 1w' still holds to the eye. Look at: FIX.798 step 3 (the read `trees` row has no reader for a MOUNTAINS room, so trees must cover the floor, not only the rim) and the peak's prominence against the east ridge, not only against 112089/112090.

## Refix 2026-12-24 (refix-g)

Branch mapedit/refix-g-1224 @ a0540e5e9d. Cause: the peak (31.19) sat under the roomless rock ridge east of it (cells 31-34), which the top rule does not count, and the walking disc of radius 4 kept trees to the rim. Changed: HS.756 by_at_least 1.5 to 4.5 (about 34.2); new HS.1108 puts 112044 at 27.4 (step up about 6.8, climb max 6.9; 112044-112046 becomes about 4.8, just over rough step 4.6); growth row impenetrable/whole; play zone PZ.peak-112047 disc radius 2.2. Numbers are the worker's choice. UNCHECKED: no bake, pictures, tests or gate; step heights, peak outline against the east ridge and the tree cover are predictions. A picture must show: from 112044 and above, 112047 clearly highest, trees and shrubs over the middle, not a bare clearing.

## Independent review 2026-12-25 · a0540e5e9d · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: a0540e5e9d
- verdict: land
- remaining: bake; peak floor pictures; 112044-112046 walk
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: trees stand on the slopes around 112047, but the summit itself is bare and it does not read as a forested peak, with higher rock close to the east (112047-overview)

Pictures:
- <storage>/verify-queue/refix-1227/MAPEDIT.1159/112047-overview.png

## Note 2026-12-27

2026-12-27, not re-fixed: the bare middle is FIX.1999. Roomless rock south-east of 112047 also reaches 36.9 against the peak's 34.19 (data/world/height.bin), so the summit does not stand out. Ask for eye-height views before judging again.

## Independent review 2026-12-27 · 755a12e1e6 · c91c12d4-c5b2-4bc9-a5f8-8fbf425fd8c2

- reviewer: c91c12d4-c5b2-4bc9-a5f8-8fbf425fd8c2
- model: inherit
- day: 2026-12-27
- sha: 755a12e1e6
- verdict: land
- check: active_area_smoke
- remaining: SE roomless ridge 36.81-36.91 coarse / 40.2-42.1 fine vs 34.1875 floor; post-bake visual check
- source: MAPEDIT.1159 independent review subagent c91c12d4-c5b2-4bc9-a5f8-8fbf425fd8c2 (2026-12-27)
- recorded_by: a9a91e17-df8f-46ad-abdc-539d15cf2989

## Audit against git 2026-12-27

Checked against git: 755a12e1e6 (mapedit/1159-forested-peak-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with AGY mapedits+fixes, who can pick it up again for what is left. Its last stage note was: Smoke and landing gate passed; needs bake 8t

## Pictures and cause 2026-12-28

Seen on main da3e28cd31: more trees and shrubs, but from the top one looks up at higher rock to the east, so still no peak. Pictures: <storage>/rented/results/main-1227-232832-3419598/pics/peak*.png. Cause: the roomless land east of 112047 is coarse land at 36.8-37.8 with crags up to 42 on it, against a floor of 34.19; hand summits and ridges only raise land and nothing lowers roomless land. mapedit/1159-1227 @ 8e5fc55e8e takes only the crags away (three region entries), so it is not handed over. Needed: a rule in the land step that keeps roomless ground around a room named as a peak or summit below that summit (79 rooms are named so), with a bake. Notes: <storage>/mapedits-1227/ten/work-1159.md.

## Independent review 2026-12-28 · 83d2c19d1a09 · independent Sonnet review 1580 and 1159

- reviewer: independent Sonnet review 1580 and 1159
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: 83d2c19d1a09
- verdict: land
- check: test_summit_land.py
- remaining: pictures after the bake: 112047 east and south-east, 16333, 18523, 119105, 16513, lakes at 8248 and 8260
- source: <storage>/mapedits-1227/ten/review-1159.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Note 2026-12-29

Missed the night bake nb10 (2026-12-28): the hand-over went to the session Bake instead of the coordinator. Goes in the 13:00 bake of 2026-12-29: after nb10 lands, merge main and send PLEASE LAND to the coordinator. Not baked or pictured yet.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
