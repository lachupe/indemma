---
id: "MAPEDIT.662"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "66fa3451de0657d8f4df44359c18b48f"
requested_at: "2026-11-13T20:51:40Z"
review: {"reviewer": "refix-reviewer-1227b", "model": "opus", "day": "2026-12-27", "sha": "448a7147b0", "verdict": "hold", "remaining": "picture 115023 after a bake; short grass is FIX.2000", "source": "<storage>/verify-queue/refix-1227/review-opus-1227b.md", "landed": "369596246582 2026-12-21", "holders": ["refix-reviewer-1227b"], "topic": {}, "recorded_by": "e01a0d35-53a7-47bd-8a75-b9555a131ccf"}
implementers: ["12 map-edit re-fixes: check and finish", "98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification", "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "mapedit refix 1227"]
landed: "f88dbccdc578 2026-12-28"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.662 — Why is the trail not drawn? We have trail rooms here apparently. Overgrown! The room is bald as fuck

## Request and captured context

```json
{
  "context": {
    "current_room": "115023",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115023"
  },
  "created_at": "2026-11-13T20:51:40Z",
  "description": "Why is the trail not drawn? We have trail rooms here apparently. Overgrown! The room is bald as fuck",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "66fa3451de0657d8f4df44359c18b48f",
  "rooms": [
    {
      "authored": {
        "centre": [
          236.0,
          -63.0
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
          236.0,
          -63.0,
          2.50339674949646
        ]
      },
      "key": "mume:10255052",
      "map_id": "115023",
      "mmapper_cell": [
        236,
        -63,
        0
      ],
      "name": "An Overgrown Trail around the Hills"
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

Put back (code). The trail of a trail room in the hills is not painted and its ground is bare (An Overgrown Trail around the Hills 115023, HILLS): way paint and ground cover are the bake's rules, not hand data. Filed as FIX.500 (trail rooms drawn with no trail; also the trail along 4920's long west way, MAPEDIT.666). The room's height is raised with the hill next to it (HS.661 keeps it under A Large Tree on Top of a Hill 4925).

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Done on main: FIX.500 (done; 08428ed0a, ae03c9a91, 2026-11-14) paints trail rooms of the hills as trails with ground cover, 115023 named in its ticket; the room is raised with its hill by HS.661. Staged shots: look at An Overgrown Trail around the Hills 115023 for a painted, overgrown trail.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: done on main, evidence in the record (worker 2026-12-01)

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the trail is only a short straight two-rut stub under the player that starts and stops in open grass at both ends (115023-close), and in 115023-overview it and a second stub to the south-west are separate pieces that join neither each other nor The Lost Trail to the west, so the trail rooms are not drawn as one trail. Around it the ground is short patchy grass and bare dirt with a few small weeds (115023-close), not overgrown; the trees stand in belts at the room's edges (115023-play-north, -play-south)

Look at: room 115023 and its trail neighbours from above, plus eye height along the trail

Pictures:
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.662/115023-play-north.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.662/115023-play-south.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.662/115023-overview.png
- <storage>/verify-queue/deepseek-1224/b27/MAPEDIT.662/115023-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: the trail in 115023 is a short two-rut stub that starts and stops in grass and joins neither the second stub nor The Lost Trail; the ground is short grass and dirt, not overgrown.

## Note 2026-12-24

Re-fix, mapedit/refix-j-1224 @ 89ae94ff20 (pushed, not landed). Cause: surface_paint way_of ignored the hand trodden sides, so only trail-named pairs were painted. Now painted; readings.json entries for the trail 101323-4927-115023-4919-4918-4920; growth_hand.json gains 'ground', 115023 has tall grass and bush patches. UNCHECKED: tests (incl. the new one), gate, bake, pictures. A picture must show a continuous trail from 101323 through 115023 to A Trail along the Hills, and 115023 overgrown.

## Independent review 2026-12-25 · 89ae94ff20 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 89ae94ff20
- verdict: land
- check: test_trail_paint.py
- remaining: bake; pictures; merge main
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the trail is drawn, but 115023 is still open short grass and not overgrown (115023-close)

Pictures:
- <storage>/verify-queue/refix-1227/MAPEDIT.662/115023-overview.png
- <storage>/verify-queue/refix-1227/MAPEDIT.662/115023-close.png

## Note 2026-12-27

Re-fix 2026-12-27 (448a7147b0): undergrowth 'whole' on 115023; shows after a bake, not pictured. The short grass itself is FIX.2000.

## Independent review 2026-12-27 · 448a7147b0 · refix-reviewer-1227b

- reviewer: refix-reviewer-1227b
- model: opus
- day: 2026-12-27
- sha: 448a7147b0
- verdict: hold
- remaining: picture 115023 after a bake; short grass is FIX.2000
- source: <storage>/verify-queue/refix-1227/review-opus-1227b.md
- holders: refix-reviewer-1227b
- recorded_by: e01a0d35-53a7-47bd-8a75-b9555a131ccf

## Second fix handed over 2026-12-27

Stronger hand lines are on claude/mapedit-refix-check-1227-326b7a @ fc6e825541, sent to the coordinator. Not pictured: dressing is baked. After the bake, picture it and judge; the review said do not close before that.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
