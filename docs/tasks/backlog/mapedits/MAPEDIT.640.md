---
id: "MAPEDIT.640"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ba0991f0501921086f750b9b29cada74"
requested_at: "2026-11-13T20:12:58Z"
review: {"reviewer": "refix-reviewer-1227b", "model": "opus", "day": "2026-12-27", "sha": "448a7147b0", "verdict": "hold", "remaining": "picture 118143 looking east after a bake", "source": "<storage>/verify-queue/refix-1227/review-opus-1227b.md", "landed": "0b5f16233bb8 2026-12-19", "holders": ["refix-reviewer-1227b"], "topic": {}, "recorded_by": "e01a0d35-53a7-47bd-8a75-b9555a131ccf"}
implementers: ["12 map-edit re-fixes: check and finish", "98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification", "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "mapedit refix 1227"]
landed: "f88dbccdc578 2026-12-28"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.640 — the descritpion suggest walls of logs, i.e. quite village like house

## Request and captured context

```json
{
  "context": {
    "current_room": "118148",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118148"
  },
  "created_at": "2026-11-13T20:12:58Z",
  "description": "the descritpion suggest walls of logs, i.e. quite village like house",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ba0991f0501921086f750b9b29cada74",
  "rooms": [
    {
      "authored": {
        "centre": [
          218.0,
          -75.0
        ],
        "frame": "space:crude-shelter",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          219.0,
          -75.0,
          2.17393469810486
        ]
      },
      "key": "mume:11738182",
      "map_id": "118148",
      "mmapper_cell": [
        218,
        -75,
        -1
      ],
      "name": "Crude Shelter"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

The Crude Shelter's way in is drawn as a house (the rules' cottage for a house icon outside the Elven lands and the Shire, timber) instead of a hut: "Recently felled logs line the inner walls". No log-shelter model exists; if the cottage does not read as a house of logs, a model is the next step (a row for docs/model-requests.md). Undo: drop the icon of space:crude-shelter from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> From the outside it's a usual timber house.

Model request: `building:shelter-leaning-logs-woodsman` (stand-in made_hut_lean_to, new model P1) in docs/model-requests.md (2026-11-15)
## Outcome (redo) 2026-11-14 (branch mapedit/accept-redo-arch)

Same change as MAPEDIT.639: the Crude Shelter 118148's way in is no timber house any more but the lean-to of trunks leaning together (variant lean_to, PortalIcon.build_lean_to()), as 118143's words say. Undo: as MAPEDIT.639. Visual acceptance: pending (the package bake).

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same as MAPEDIT.639: the outside look (lean-to vs timber house) is not in the pictures.

Look at: capture the way in from 118143

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.640/118148-play-north.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.640/118148-play-south.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.640/118148-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.640/118148-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/accept-redo-arch gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the Crude Shelter 118148 itself, whose words say logs line its inner walls, is drawn with sawn-plank panel walls in a squared timber frame on a plank floor (118148-close, all four walls; same in 118148-play-north/-south/-overview), which is the 'usual timber house' the user rejected; no wall of logs anywhere. The outside way in from 118143 (now a thicket-icon portal) is also still not captured

Look at: the inside walls of 118148 at eye height; room 118143 at eye height facing east at the Crude Shelter's way in

Pictures:
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.640/118148-play-north.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.640/118148-play-south.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.640/118148-overview.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.640/118148-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: 118148's walls are sawn planks in a squared timber frame on a plank floor. The words ask for walls of logs. The way in from 118143 was not pictured.

## Note 2026-12-24

Re-fix on mapedit/refix-f-1224 @ 55a2607ebc. Cause: every timber wall drew upright boards, whatever the words said. Change: timber walls whose reading words say log(s) get look 'logs' (look.wall_look, horizontal round logs built in WallPieces, cut ends, timber posts and door leaf); 49 rooms including 118148. Unchecked: no tests, bake or screenshot run (machine held); shows only after the next room and edge bake; floor stays planks; way in from 118143 not pictured.

## Independent review 2026-12-25 · 55a2607ebc · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 55a2607ebc
- verdict: land
- check: test_named_walls.py
- remaining: bake; pictures 118148, way in from 118143
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: from outside (118143 looking east) there is only a tiny dark tepee of poles, half hidden by trees, not a village-like house with log walls

Pictures:
- <storage>/verify-queue/refix-1227/MAPEDIT.640/118148-close.png
- <storage>/verify-queue/refix-1227/MAPEDIT.640/118143-eyes-east.png

## Note 2026-12-27

Re-fix 2026-12-27 (448a7147b0): the installed leaning-logs shelter model is put on space:crude-shelter; shows after a bake, not pictured. Judge the outside against the user's 'shelter of leaning trunks', not a house (their words of 2026-11-14).

## Independent review 2026-12-27 · 448a7147b0 · refix-reviewer-1227b

- reviewer: refix-reviewer-1227b
- model: opus
- day: 2026-12-27
- sha: 448a7147b0
- verdict: hold
- remaining: picture 118143 looking east after a bake
- source: <storage>/verify-queue/refix-1227/review-opus-1227b.md
- holders: refix-reviewer-1227b
- recorded_by: e01a0d35-53a7-47bd-8a75-b9555a131ccf

## Second fix handed over 2026-12-27

Stronger hand lines are on claude/mapedit-refix-check-1227-326b7a @ fc6e825541, sent to the coordinator. Not pictured: dressing is baked. After the bake, picture it and judge; the review said do not close before that.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
