---
id: "MAPEDIT.981"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b96575265296ae67ab3d9abb8281cf59"
requested_at: "2026-11-18T21:18:54Z"
implementers: ["37f7f222-2881-44e8-99bb-5bc440550733", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-981"]
landed: "8cc60566ed1a 2026-12-24"
landed_work: "fd3899faa2c9"
review: {"reviewer": "independent Opus review, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "8cc60566ed1a", "verdict": "land", "check": ["way_records_smoke"], "remaining": "bake, then a picture of 17932 east: one door, the castle's own", "source": "<storage>/mapedit-batch/1223/sessions/review-c.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "8cc60566ed1a 2026-12-24"}
asked_user: "2026-12-24 8cc60566ed1a 6ef6bae39484326a the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.981 — there should be no second entrance, this house entrance may go

## Request and captured context

```json
{
  "context": {
    "current_room": "17932",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17932"
  },
  "created_at": "2026-11-18T21:18:54Z",
  "description": "there should be no second entrance, this house entrance may go",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b96575265296ae67ab3d9abb8281cf59",
  "rooms": [
    {
      "authored": {
        "centre": [
          375,
          -96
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
          375,
          -96,
          2.08984375
        ]
      },
      "key": "mume:16669669",
      "map_id": "17932",
      "mmapper_cell": [
        375,
        -96,
        0
      ],
      "name": "A Hidden Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:19:00.481Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the second way into the ruined keep, from A Hidden Trail 17932 east, draws no house (portal look none on space:ruins-of-a-keep). Spec tools/place_by_hand/hand_20261119_hidden_trail.json. Undo: drop the space entry, apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Well, not done yet. We actually tried

Capture rooms: 17932

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261119_hidden_trail.json; BUT stage_note: acceptance 2026-11-20: broken, see the reco
- the branch field was: mapedit/pack-1119

## Map-edit package 2026-12-21

A fresh picture comes first; no fix is filed yet. 17932, 2026-11-18: "there should be no second entrance, this house entrance may go". The house is off by hand. The data still has `wallkits/mannish/gate` on 17932:east|66714:west. If the picture shows it: a portal with the look "none" draws no doorway either.

## Session 2026-12-23

Cause: the castle model (gem.savage-garden, cell east of 17932) has its own door on that face (leaf_east_17932), and the game still hung the kit gate arch and door at the middle of the same side (ways.json row 17932:east|66714:west, frame laid), so the trail saw two entrances. The 11-19 line had removed only the portal's house piece. Fix: a gem model's own leaf now takes over its way, as a palisade ring gate already does (bake/ways/way_records.py gem_doors()). Also moves 15757 west, 111503 east, 111659 west. Not seen in the game. Branch claude/mapedit-981-4be63e @ 7a2ab2e2ef. Views: 17932 east, 15757 west, 111503 east, 111659 west.

## Independent review 2026-12-23 · 8cc60566ed1a · independent Opus review, fresh context

- reviewer: independent Opus review, fresh context
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 8cc60566ed1a
- verdict: land
- check: way_records_smoke
- remaining: bake, then a picture of 17932 east: one door, the castle's own
- source: <storage>/mapedit-batch/1223/sessions/review-c.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
