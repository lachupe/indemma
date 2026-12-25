---
id: "MAPEDIT.598"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "41ec0c48b2b4fe0bf68f0d5463f270ff"
requested_at: "2026-11-12T22:49:53Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.598 — This trail apparently was misread. this path goes along hills, its is not the hill itself. hills are

## Request and captured context

```json
{
  "context": {
    "current_room": "120824",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120824"
  },
  "created_at": "2026-11-12T22:49:53Z",
  "description": "This trail apparently was misread. this path goes along hills, its is not the hill itself. hills are apparently to the north. south is some ancient wall. same in the room east, about the same in the room south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "41ec0c48b2b4fe0bf68f0d5463f270ff",
  "rooms": [
    {
      "authored": {
        "centre": [
          210.0,
          -109.0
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
          210.0,
          -109.0,
          4.75713300704956
        ]
      },
      "key": "mume:2106033",
      "map_id": "120824",
      "mmapper_cell": [
        210,
        -109,
        0
      ],
      "name": "Path along Some Hills"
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

## Triage 2026-11-14 (arch worker, intake of 11 desktop requests)

Group A, the blocker/hills class around 1204xx-1208xx (MAPEDIT.589-598): a closed side drawn as a walkable slope or rock where the
words name a cliff, thorns, thistles, a ditch or an old wall, and rooms drawn as hills that only lie along hills. These are the
samples of RC1, the blocker/hills redo (FEAT.226 round 7, branch feat/226-hills-r7 c3d54388b, coded, NOT baked or landed;
plan storage-notes/blockers/blocker-looks-plan-2026-11-12.md). Owner: that track, not a mapedit batch. Do not hand-fix these rooms;
verify each one against its words after feat/226-hills-r7 lands, and only what it leaves wrong becomes a hand fix.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1385 (A room whose name only mentions a hill is lifted as the hill itself).

One part belongs to FIX.798; see its note of 2026-12-21.

## Fix ready, 2026-12-23

The rooms at 120824 are mended by FIX.1385 (fix/1385-beside-a-hill-1223 @ dde5120e61), which needs the bake after tonight's. Solved heights: 120824 22.3 to 14.6 with no hill lift, east 120823 14.3, south 120825 13.5, the valley north 18.0. The hand's wall lines for this request in data/overlays/sides_hand.json are untouched. Check after the bake: the path falls gently to the east and south, and what stands on 120824's north and west sides (its text has steep banks there).

## Status 2026-12-23

Looked into today; it waits on FIX.1385 (a name that only mentions a hill). floor 21.89 vs 120823 17.31 and 120825 20.26: still a lifted hill; walls laid by hand

## Fix handed over again, 2026-12-23

FIX.1385 is now fix/1385-beside-a-hill-1223 @ ede953d5e6, on FIX.1347's cured tip 4350ccc8f3. The solved heights of 120824, 120823, 120825 and 120693 are the same as noted above. The checks after the bake are unchanged.

## Outcome 2026-12-24: met

The lifted hill was FIX.1385. On main since b0bf5cc589 or later (checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
