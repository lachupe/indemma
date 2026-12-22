---
id: "MAPEDIT.573"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "34c0f3f68d891c807a66633a1cdfa21c"
requested_at: "2026-11-13T16:09:42Z"
closed: "2026-12-12"
---

# MAPEDIT.573 — i bet this whole place has no paved road and no proper walls of stone. This is a dunlending place.

## Request and captured context

```json
{
  "context": {
    "current_room": "12855",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12855"
  },
  "created_at": "2026-11-13T16:09:42Z",
  "description": "i bet this whole place has no paved road and no proper walls of stone. This is a dunlending place.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "34c0f3f68d891c807a66633a1cdfa21c",
  "rooms": [
    {
      "authored": {
        "centre": [
          309.0,
          -191.0
        ],
        "frame": "space:a-small-encampment",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-small-encampment",
        "position": [
          309.0,
          -191.0,
          0.0
        ]
      },
      "key": "mume:6572603",
      "map_id": "12855",
      "mmapper_cell": [
        309,
        -191,
        0
      ],
      "name": "A Small Encampment"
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

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

Package with FIX.484; siblings MAPEDIT.572, MAPEDIT.574. Words-first rule: FEAT.274.

## Outcome 2026-11-13 (batch 1113)

Outcome 2026-11-13 (batch 1113, branch mapedit/batch-1113): A Small Encampment (12855, terrain CITY, culture unnamed) and the Chicken Coop (12857) now read culture dunlending (materials culture dunlending, floor earth for the street): the rules lay an earth street and fence the yards for a Dunlending place (MaterialRule.TIMBER_CULTURES, Settlements.timber_village()) instead of paving and stone walls. The huts (12854, 12858, 12859) and the corral (12856) already read dunlending. Spec hand_20261113_dunland_camp.json. Undo: drop the three room lines (mume:6572603, mume:14991184, mume:3498774) from layout_hand.json. Visual acceptance: pending (no preview bake or captures made; the lead batches the bake). Left: the camp's outside look from 12864 (the instance model, space:a-small-encampment) is still the rules' hut icon; no Dunlending camp model fits yet (question in FIX.484).

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> East should be a SMALL HUT, not numenorean stronghold

## Worker me1115b 2026-11-15 (branch mapedit/me1115b)

The user's east is Inside a Rough Shelter 12858 (walls of treated animal hides, with the Winter Store 12859): the rules drew it as a walled stone building on paving (picture before). It is now an instance of its own, standing as the round hide hut model (Hut_Round_Hide.glb, 0.7 cell, facing the street, on the cell east of 12855). Spec hand_20261113_dunland_camp.json, space:inside-a-rough-shelter. Undo: drop that entry and apply again.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/me1115b@79d20237a
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Picture check 2026-12-11

Room 12855, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b3/MAPEDIT.573/12855-play-east.png (one orbit view, laptop).

Verdict: pass. Dunlending look: thatched round huts, palisade fences, cobbled yards and timber-walled corral; no stone walls.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: pass (Dunlending look: thatched round huts, palisade fences, cobbled yards and timber-walled corral; no stone walls.)
