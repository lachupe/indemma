---
id: "MAPEDIT.741"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c89ab0c8abe6907f32c5789de5ca752d"
requested_at: "2026-11-14T16:17:20Z"
implementers: ["17 orphaned map edits from Mapedits", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedit tickets from Cloudflare", "Mapedits", "aa82079d-2d62-4806-aa7d-f30a19e14972", "d6fe6351-f916-4e1f-be8e-329aebfdbd7a"]
landed: "4fafb847b84b 2026-12-28"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.741 — same stairs thing to the west down here. eastern stair is a secret and needs a doorleaf

## Request and captured context

```json
{
  "context": {
    "current_room": "5424",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5424"
  },
  "created_at": "2026-11-14T16:17:20Z",
  "description": "same stairs thing to the west down here. eastern stair is a secret and needs a doorleaf",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c89ab0c8abe6907f32c5789de5ca752d",
  "rooms": [
    {
      "authored": {
        "centre": [
          295,
          -81
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-hollow-ridge",
        "position": [
          295,
          -81,
          -0.652173936367035
        ]
      },
      "key": "mume:9553324",
      "map_id": "5424",
      "mmapper_cell": [
        296,
        -86,
        0
      ],
      "name": "A Stone Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:17:25.647Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Not a hand edit: as MAPEDIT.740, the opening west toward 5425 is block B10 / FEAT.272 S3; the hidden way up east to Cave in the Hillside 5400 wanting a door leaf is the hidden-way look (FEAT.272, "Hidden ways ... as D4"). Left for that track.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.272 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Looked into today; it waits on FEAT.272 (ways up and down drawn from the words). edge 5400:west|5424:east lined walls; openings toward the stairs not provable

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: test_edges_records.py
- remaining: The secret east stair has no door leaf (FEAT.272).
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e

## Handed to the coordinator 2026-12-27

Its work is on claude/mapedit-orphans-1227-abd506 at ba7ff617707a34f188d30e357562076b5b1240c7, sent with PLEASE LAND (message 898010e3ea45). No Fixes trailer; after landing, what the review record names as remaining is still open.

## What is built, 2026-12-27

The secret stair up to 5400 has a leaf (Hatch_up/DoorLeaf): a flat stone 1.5 x 0.7 x 1.9 at the FOOT of the stair, which reads as rubble, not a door; nothing hangs at the top, though the door's name from 5424 is 'stairtop'. Cause: a stair climbed on the ground (ground_way anchor) takes the fixed 'ground' hatch row at the way's start (way_shape.hatch); 73 doored vertical edges share the rule's code. Open question for the user: a slab at the stair's top, or the stone at the foot.

## Rule and fix 2026-12-27

The user's words ('eastern stair is a secret and needs a doorleaf') name no height; the door's own name from 5424 is 'stairtop'. 30 doored ways up are climbed on the ground; all hung their lid at the foot. Fix on claude/mapedit-defects-1227 (34234bcdfa): the lid stands at the route's highest point. 16 top out inside their room; 14 top out beyond its wall, 5424 among them, where the lid lies on the floor of the room above, as a well stair's does (FIX.1087). Where no opening is cut toward the stair (MAPEDIT.740, 742, FEAT.272) that lid is not visible from the room below. arrow_way_smoke, way_openings_smoke, way_kind_rules_smoke, architecture_smoke pass; pictures and review to follow.

## Review 2026-12-27: held

Opus review of 34234bcdfa: hold. In 5424 the moved lid goes past the wall and by calculation is mostly sunk in 5400's floor, so the request is not shown met; the highest route point is not always the stair's top (12124, 16267, 113880); the way.lid row in facts.json and tools/ways_census.gd still say the old place; the test covers one flat-topped step only. Waits for the pictures and the user's choice. Not handed over.

## Pictures 2026-12-27: change reverted

With the lid at the stair's top, 5424 shows no door at all (seen from inside and from above) and 5400 shows none either; the stair's head is behind the wall. Reverted, so the flat stone at the foot stands as before. A door at the top needs the wall opened toward the stair first (MAPEDIT.740, 742, FEAT.272), then the review's points: the head is not always the highest route point (12124, 16267, 113880), facts.json row way.lid, tools/ways_census.gd.

## Note 2026-12-27

2026-12-27: picked up again on claude/mapedit-741-stairs from 6867564262. West (5424|5425): already pierced by 2f210c9942 (flight_beside), which is in the handed-over batch and not on main; it shows only after a bake. East (5424|5400, secret stair): the rule skips doored stairs. It changes two doored stairs on the 2026-12-27 19:01 built edges: 5400:down|5424:up (stairs) and 109557:down|109560:up (slope). A leaf there needs: the side edge carrying the up exit's hidden door; the client reading that leaf's state and discovery by exit up, not east; the flight laid behind the door; a passage in 5400's cave shell. Not the whole of FEAT.272. Nothing changed in code yet; after pictures need a trial bake.

## Note 2026-12-27

East secret stair 5400/5424, branch claude/mapedit-741-stairs @ 028ac61783: side edge opening with the exit door (bake) and leaf read by up/down exit (client) done and tested. Not done: move the flight's lower end to the shared side plane and cut the passage in 5400's cave shell. Do not land before those two: the leaf would stand in the middle of the stair run. Needs a bake to verify.

## Note 2026-12-27

Layer 3 done on claude/mapedit-741-stairs @ 6adc26c9b2 (not landed): the doored flight's stair runs from the shared side into the upper room, behind its leaf (ground_plan.behind_leaf). 11 covering Python modules pass on the rented machine (361 tests); no bake, nothing seen in the client. bake.needs wakes, for the whole branch: 3, 3l, 3r, 5, 5h, 6e, 6w, 7, 7c, 7s, 8, 8f, 8g, 8s, 8t, world (part of these come from main's merge). Layer 4 not done: both pairs are hidden, so the rock stays uncut (ADR 0506) and after finding the stair would lie inside the upper room's solid floor. It needs a new found-secret patch with a ramped trench: bake/cave_shell/rooms.py collects the hidden flight, secrets.py cuts it from the flight's run (not a side) without flattening the ramp, the client keys it by room:down (CaveSecretDraw, CaveSecretFaces); verifiable only with a bake. Take the change out by reverting 6adc26c9b2, c83b135af1, 028ac61783, c09addba1a, 775f1e6e79.

## Floor opening 2026-12-27

The floor opening above the stair is MAPEDIT.1578. West (5424|5425): 2f210c9942, in the batch on claude/mapedit-orphans-1227-abd506, opens that wall once baked. 741 stays open until pictures after the bake show the door in 5424. Other doored stairs the rule changes: 109557/109560 only (census of the predicate over the map seed).

## Pictures after the bake, 2026-12-28

West: stair 5425 to 5424 goes through an open wall, good. East (secret, 5424 up): a tall boulder stands right before the door frame and hides the leaf, another sits over the lintel into the ceiling. Not met. stairW, stair5424, stair5424e. arch storage/rented/results/main-1228-083721-3955778 (main deb2541994)

## Note 2026-12-28

The boulder in front of the secret door was its leaf: the name stonestair was read as rock. Fixed on fix/slab-and-stairdoor-1228 @ b9995f74a5: a stone leaf like stonedoor. gate PASSED b9995f74a5 (fix-slab-and-stairdoor-1228-1228-114653-2602470); handed over for the 13:00 bake 12-28. NOT seen yet: after the bake take 5424 east unfound and found. The same leaf at 5426 west leaves two black corners beside its round top in a square opening; check 5424 for it.

## Note 2026-12-28

In bake nb5-1228. LEFT after it lands: pictures of 5424 on the rented machine, unfound and found: '#discovery unfound|found' with '#view a:5424:eyes:90', '#view b:5424:orbit:0:0.7:26', '#view c:5425:orbit:0:0.7:26'. Pass: no boulder beside or over the frame, a stone leaf once found, a plain wall before. Known risk: black corners beside the round-topped leaf in a square opening, as at 5426 west today. Shot script to copy: arch storage/slabdoor-1228/shots.sh. The user's words 12-28: 'Fix both. Give the slab rock texture and clear the boulders from the secret door'. (note from the session 'Mapedit tickets from Cloudflare', which the user archives today; no session follows this up)

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
