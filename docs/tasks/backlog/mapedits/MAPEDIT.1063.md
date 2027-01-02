---
id: "MAPEDIT.1063"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "85c7504fd6add3495bfcf90753131fbe"
requested_at: "2026-11-19T00:38:04Z"
verification: {"visual": "107778 west, 8107 north, 8348 south after the bake: door, frame and cliff"}
topic_plan: "self"
fast_check: "covered_side_leaf_smoke, test_side_rim.py"
deep_check: "the three pictures after the bake"
implementers: ["13927d6c-bc79-4fc5-b259-a0a893c88531", "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "7c9c9544-631c-59f0-8b4a-404938212f80", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit orphans", "Mapedits", "Pull", "Ten map edits 1227"]
landed: "aac63a04ea42 2027-01-02"
review: {"reviewer": "indemma-reviewer (review round 0102, fresh read-only agent)", "model": "opus", "day": "2027-01-02", "sha": "00ac16f9a702", "verdict": "hold", "check": ["covered_side_leaf_smoke", "test_side_rim.py"], "remaining": "the south half of 107778 west has no wall in the baked side pieces (one low rock where the builder's run had 5 wall pieces); pictures of 8107 north and 8348 south from the landed bake; streaks are FIX.2512", "source": "<storage>/topics/reviews-0102/review-2528-1063.md", "holders": ["independent reviewer of the cave and door", "indemma-reviewer (review round 0102, fresh read-only agent)"], "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad", "landed": "aac63a04ea42 2027-01-02"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the south half of 107778 west has no wall in the baked side pieces (one low rock where the builder's run had 5 wall pieces); pictures of 8107 north and 8348 south from the landed bake; streaks are FIX.2512; a closing verdict (the review of 2027-01-02 by independent reviewer of the cave and door, indemma-reviewer (review round 0102, fresh read-only agent) says hold)"
---

# MAPEDIT.1063 — totally missing the door and blocked exit here. rocks are not representing enough

## Request and captured context

```json
{
  "context": {
    "current_room": "107778",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107778"
  },
  "created_at": "2026-11-19T00:38:04Z",
  "description": "totally missing the door and blocked exit here. rocks are not representing enough",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "85c7504fd6add3495bfcf90753131fbe",
  "rooms": [
    {
      "authored": {
        "centre": [
          542,
          -77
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
          542,
          -77,
          3.86379075050354
        ]
      },
      "key": "mume:4156831",
      "map_id": "107778",
      "mmapper_cell": [
        542,
        -77,
        0
      ],
      "name": "Rocky Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:38:10.255Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Rocky Hills 107778's closed west side ("The view to the west is blocked by a steeply ascending hillside ... the rock wall") is a hand side line of kind cliff (data/overlays/sides_hand.json, line mapedit1063-rocky-hills-west). Undo: drop that line.

Left 2026-11-19: needs code: its north door to Steep Hillside 107779 is not drawn, a matter for the doors and sides drawing (FIX.375 track). Visual acceptance: pending.

## Acceptance

- At 107778 a door stands in the west side and the way out is seen to be open or shut, not blocked by rock.
- The rock round it reads as a cliff.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Still the same

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1350 (A side closed by a drop looks open from above: give its rim a standing course), and this ticket waits for it.

## Status 2026-12-23

Looked into today; it waits on FIX.1350: it does not cover this place yet. NOT fixed as claimed: 107778 W rim course covers only half the line (50% at 1.0, gap 8; 13 pieces, all on one half). FIX.1350 offline said 100%. North door leaf 1.2x2.2 boulder in a cliff course

## Picture check 2026-12-27

Pictures of a4164a3b9c on the released bake (rented run 1227-011143). North of 107778 still has no door leaf to 107779. The covered west side waits for the bake.

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: test_side_rim.py
- remaining: The north door leaf to 107779 is missing.
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e

## Handed to the coordinator 2026-12-27

Its work is on claude/mapedit-orphans-1227-abd506 at ba7ff617707a34f188d30e357562076b5b1240c7, sent with PLEASE LAND (message 898010e3ea45). No Fixes trailer; after landing, what the review record names as remaining is still open.

## Correction 2026-12-27

The north door to 107779 is built: a rock leaf with two shoulder stones (node Way_107778_north at ba7ff61770). The review's remaining line and the earlier 'no door leaf' note were wrong, read from a small picture. No code changed; it waits for the user's look.

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

o107778, w107778: the north rock door stands; the west side has rocks on its northern half only, the southern half is open. claude/mapedit-orphans-1227-abd506 (side rim) is handed over and not on main: picture again after it lands. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1063w, m1063n: rock door in the north, rocks along the west side.

## Picture check 2027-01-01, main 7905a77fa8

Fail. The north door reads as a loose standing stone with open ground beside it; the west is a loose row of boulders, not the rock wall of the text. In work on mapedit/cave-door-0101. This corrects the milder picture check of 2026-12-31.

## Independent review 2027-01-01 · 012d23674770 · independent reviewer of the cave and door

- reviewer: independent reviewer of the cave and door
- model: opus
- day: 2027-01-01
- sha: 012d23674770
- verdict: hold
- check: covered_side_leaf_smoke, test_side_rim.py
- remaining: door part LAND; west cliff: evidence for step 8t, a picture, white streaks
- source: <storage>/topics/town-reports-1231/REVIEW-CAVE-DOOR.md
- holders: independent reviewer of the cave and door
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2027-01-02 · 00ac16f9a702 · indemma-reviewer (review round 0102, fresh read-only agent)

- reviewer: indemma-reviewer (review round 0102, fresh read-only agent)
- model: opus
- day: 2027-01-02
- sha: 00ac16f9a702
- verdict: hold
- check: covered_side_leaf_smoke, test_side_rim.py
- remaining: the south half of 107778 west has no wall in the baked side pieces (one low rock where the builder's run had 5 wall pieces); pictures of 8107 north and 8348 south from the landed bake; streaks are FIX.2512
- source: <storage>/topics/reviews-0102/review-2528-1063.md
- holders: independent reviewer of the cave and door, indemma-reviewer (review round 0102, fresh read-only agent)
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad
