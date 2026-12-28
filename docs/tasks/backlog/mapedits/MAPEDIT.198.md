---
id: "MAPEDIT.198"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "929c3dc503faa04cfcc28707ad1d40f5"
requested_at: "2026-10-31T12:23:32Z"
review: {"reviewer": "refix-reviewer-1227b", "model": "opus", "day": "2026-12-27", "sha": "448a7147b0", "verdict": "hold", "remaining": "picture 108350 after a bake; corpses wait on prop:skeleton-animal-lying", "source": "<storage>/verify-queue/refix-1227/review-opus-1227b.md", "landed": "0b5f16233bb8 2026-12-19", "holders": ["refix-reviewer-1227b"], "topic": {}, "recorded_by": "e01a0d35-53a7-47bd-8a75-b9555a131ccf"}
implementers: ["12 map-edit re-fixes: check and finish", "98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification", "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "mapedit refix 1227"]
landed: "f88dbccdc578 2026-12-28"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.198 — The room description literally says- LITTERED with decaying corpses of animals and bones etc. We hav

## Request and captured context

```json
{
  "context": {
    "current_room": "108350",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108350"
  },
  "created_at": "2026-10-31T12:23:32Z",
  "description": "The room description literally says- LITTERED with decaying corpses of animals and bones etc. We have just one skull. This needs to be addressed in an extra study. This needs to be properly drawn. Very important",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "929c3dc503faa04cfcc28707ad1d40f5",
  "rooms": [
    {
      "authored": {
        "centre": [
          45.0,
          -45.0
        ],
        "frame": "space:abandoned-mine-shaft",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:abandoned-mine-shaft",
        "position": [
          45.0,
          -45.0,
          0.0
        ]
      },
      "key": "fp:932e7f989df6",
      "map_id": "108350",
      "mmapper_cell": [
        45,
        -45,
        0
      ],
      "name": "Bear Hideaway"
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

## Batch 2026-10-31

The study is FEAT.167.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.167.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Model plan (2026-12-11)

- Thing: `prop:skeleton-animal-lying (bones); installed prop:carcass-animal-large and prop:carcass-animal for the bodies`
- Classification: ALREADY-WANTED
- Place: map room 108350 Bear Hideaway (the Lhun Valley), a cave littered with decaying corpses of deer and elk
- Culture: neutral (a bear lair)
- Tone: grim, rotting, dark
- Existing models checked: assets.py find corpse, carcass, bones: prop:carcass-animal-large, prop:carcass-animal, prop:skeleton-lying-humanoid installed; prop:skeleton-animal-lying requested; the study is FEAT.167
- Verdict: Bodies: READY (installed carcass props, amount words scatter them: FIX.797 step 6). Bones: the animal-skeleton row, MAPEDIT.198 added to it.
- Importance: P3

Waits on model: prop:skeleton-animal-lying

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 108350-close.png shows the Bear Hideaway floor as mostly bare rock with only a few flat black shapes and one small pale bone pile near the bottom wall; it is not littered with decaying corpses of animals and bones, and the few shapes are not properly drawn. The dim overview/play pictures show the same sparse scatter, not litter.

Look at: room 108350, the room floor (108350-close.png; 108350-overview.png)

Pictures:
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.198/108350-play-north.png
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.198/108350-play-south.png
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.198/108350-overview.png
- <storage>/verify-queue/deepseek-1224/b26/MAPEDIT.198/108350-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: 108350's floor is bare rock with a few flat black shapes and one small bone pile. The words say littered with decaying corpses of animals and bones; the user called this very important.

## Note 2026-12-24

Re-fix on mapedit/refix-f-1224 @ 3484a9e105. Cause: the first reading's invented n:4 survived the reread's 'covers', so exactly 4 were drawn; deer/elk corpses drew as human bodies; no bones item. Change: amounts.with_reread drops the kept count for a littered mass; looks.corpse_fits draws animal corpses as carcasses; hand placement of littered bones on 108350 (layout_hand, no bake needed). Unchecked: no tests, bake or screenshot run (machine held); carcasses and the 24-36 pieces show only after the next props bake; no animal skeleton model is installed.

## Independent review 2026-12-25 · 55a2607ebc · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 55a2607ebc
- verdict: land
- check: test_props_bake.py
- remaining: props bake; picture 108350
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 108350 is now strewn with remains, but many are crude shapes (smooth brown ovals, black parallel strokes, star and cross blobs) that do not read as properly drawn bones or decaying corpses (108350-overview)

Pictures:
- <storage>/verify-queue/refix-1227/MAPEDIT.198/108350-overview.png

## Note 2026-12-27

Re-fix 2026-12-27 (448a7147b0): a smaller heap of bones in place of 24 small kit bits; shows after a bake, not pictured. The real gap is the animal skeleton model, prop:skeleton-animal-lying in docs/model-requests.md (requested, P3); this ticket stays with it.

## Independent review 2026-12-27 · 448a7147b0 · refix-reviewer-1227b

- reviewer: refix-reviewer-1227b
- model: opus
- day: 2026-12-27
- sha: 448a7147b0
- verdict: hold
- remaining: picture 108350 after a bake; corpses wait on prop:skeleton-animal-lying
- source: <storage>/verify-queue/refix-1227/review-opus-1227b.md
- holders: refix-reviewer-1227b
- recorded_by: e01a0d35-53a7-47bd-8a75-b9555a131ccf

## Second fix handed over 2026-12-27

Stronger hand lines are on claude/mapedit-refix-check-1227-326b7a @ fc6e825541, sent to the coordinator. Not pictured: dressing is baked. After the bake, picture it and judge; the review said do not close before that.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
