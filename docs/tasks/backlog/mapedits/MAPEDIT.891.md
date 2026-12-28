---
id: "MAPEDIT.891"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "27496b4ca2a9318206e32b9f102715a6"
requested_at: "2026-11-16T21:18:07Z"
implementers: ["0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "7a023b8d-2233-4480-8d71-f80cd1c8ef79", "Open mapedit tickets", "mapedit-891"]
landed: "938ef69716b0 2026-12-27"
landed_work: "7dcb7b265421"
review: {"reviewer": "trunk-reviewer-1226", "model": "opus", "day": "2026-12-26", "sha": "0485f18fc282", "verdict": "land", "check": ["test_trunk_hollow.py"], "remaining": "found refresh, bake, pictures 121459 121460 109118 17173 106928", "source": "<storage>/topics/mapedits-1226/review-891.md", "topic": {}, "recorded_by": "0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe", "landed": "938ef69716b0 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.891 — actually a hollow trunk icon

## Request and captured context

```json
{
  "context": {
    "current_room": "121459",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "121459"
  },
  "created_at": "2026-11-16T21:18:07Z",
  "description": "actually a hollow trunk icon",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "27496b4ca2a9318206e32b9f102715a6",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -114
        ],
        "frame": "space:inside-a-rotten-tree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-a-rotten-tree",
        "position": [
          209,
          -114,
          0
        ]
      },
      "key": "mume:4119350",
      "map_id": "121459",
      "mmapper_cell": [
        209,
        -114,
        0
      ],
      "name": "Inside a Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:18:12.317Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Same change as MAPEDIT.890: the hollow trunk model is the instance's icon (spec hand_20261116_rotten_tree.json). Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> no trunk yet

Capture rooms: 121459

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> room is still a leafy enclosure with a stone wall; no hollow trunk icon visible

Look at: 121459 close view showing a trunk

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.891/121459-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.891/121459-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.891/121459-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-875 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2252.json):

> waiting for the caves-based replacement. not yet done

## Verification 2026-12-20: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Both play views, the overview and the close view of room 121459 show an open grassy stone-and-shrub enclosure with a gate. The requested hollow trunk and cave-like interior are absent.

Look at: Room 121459 interior from the north and south play views.

Pictures:
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.891/121459-play-north.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.891/121459-play-south.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.891/121459-overview.png
- <storage>/ticket-shots/coordinator-2536faa25670/MAPEDIT.891/121459-close.png

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.657 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

No code change. Data of the 12-23 12:30 bake (read, not pictured): (1) the icon is there: the way north of 121458 draws Tree_Trunk_Giant_Chamber (space:inside-a-rotten-tree, front 12.8 m; the model is 10.3 x 8 x 10.3 m). (2) Inside 121459 nothing shows a trunk: FEAT.657 slice 2 gives 121459/121460 a lying log (Hollow_Oak_Trunk_Fallen_Span, 32 x 6 x 7.9 m against its own 36 x 6.6 x 8.6, running north-south), but the game hides it while the figure is in either room (WallFade.update_trunk). The hollow inside is the FEAT.657 shell slice, which the user asked to wait for (12-17). No hand line: a model put in the room would replace that decision, and the trunk models are outsides, inside pictures unchecked. For FEAT.657: it reads this trunk as lying (level exits only), 121458 words say a decayed tree that "stands out". Branch claude/mapedit-891-accfd5 @ 112ba7227f (no commit). View: inside-a-tree:121459:orbit:0:0.7:25

## Status 2026-12-23

Looked into today; it waits on FEAT.657 (rooms inside a tree trunk).

## Picture 2026-12-26

On main 7f443584cd 121459 is still a yard with field walls, hedges and a gate: no trunk inside. The inside slice of FEAT.657 (a round wooden hollow) was never built, and the user closed FEAT.657 on 12-25. <storage>/ticket-shots/mapedits-1226/trunk-in.png. Waits on the user: build the inside or close.

## Decision 2026-12-26

The user, asked what should happen with the hollow trunk one can enter: "Build the inside" (a hollow-wood interior for the room; the ticket stays open until then).

## Independent review 2026-12-26 · 0485f18fc282 · trunk-reviewer-1226

- reviewer: trunk-reviewer-1226
- model: opus
- day: 2026-12-26
- sha: 0485f18fc282
- verdict: land
- check: test_trunk_hollow.py
- remaining: found refresh, bake, pictures 121459 121460 109118 17173 106928
- source: <storage>/topics/mapedits-1226/review-891.md
- recorded_by: 0fc0e7ae-d4ba-45fe-aa8d-3d2438043dfe

## Hand-over 2026-12-27

Tip handed over for the second bake: fix/shell-roofs-and-built-rooms-nb2-1226 @ 7dcb7b2654 (the stage line still names the older aaecaebba4).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
