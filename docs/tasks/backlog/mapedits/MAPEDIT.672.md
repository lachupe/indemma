---
id: "MAPEDIT.672"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "766a9607297fdf753cb298bc333a21df"
requested_at: "2026-11-13T21:06:06Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.672 — this should be ruins of a citadel.

## Request and captured context

```json
{
  "context": {
    "current_room": "4574",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4574"
  },
  "created_at": "2026-11-13T21:06:06Z",
  "description": "this should be ruins of a citadel.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "766a9607297fdf753cb298bc333a21df",
  "rooms": [
    {
      "authored": {
        "centre": [
          234.0,
          -81.0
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
          234.0,
          -81.0,
          2.05927300453186
        ]
      },
      "key": "mume:13768167",
      "map_id": "4574",
      "mmapper_cell": [
        234,
        -81,
        0
      ],
      "name": "Ruins of a Citadel"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Partly done: the cellar below is a ruined Dunedain stair-head site (instances_hand, MAPEDIT.671). The ruined citadel itself above (fallen moss-grown stone blocks in a circle round a 30-yard pit) has no model: it waits on the row `building:numenorean-fort-ruined` (raised to P2, this ticket added) or `module:numenorean-wall-ruined-run`, both briefed, not made. Visual acceptance: pending.

See also (ticket cleanup 2026-12-01): MAPEDIT.726 (better entrances; ruins of a citadel asked again) and MAPEDIT.932 (still, no ruins? Citadel?, a later re-report). Same room, related ask: the verifier judges them together.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Model plan (2026-12-11)

- Thing: `building:numenorean-fort-ruined (installed 2026-11-15, 10,185 triangles, pack meshy-mapedit-models, waiting for its integrator)`
- Classification: READY
- Place: map room 4574 Ruins of a Citadel (the Old East Road): fallen moss-grown blocks round a 30-yard pit; also 726 and 932
- Culture: Dunedain / Numenorean (Cardolan-Rhudaur fort and citadel)
- Tone: ancient, ruined, mossy, grey
- Existing models checked: request list row building:numenorean-fort-ruined (installed); module:numenorean-wall-ruined-run (modelled), building:numenorean-tower-ruined-shell (modelled); not checked in keep/
- Verdict: READY/FIT: group 672 / 706 / 683 on this one model. The citadel is a ring of blocks round a pit, so check that the fort fits that ground; if it does not, a place study first (a ruined-citadel gem) would be a new request.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Carried over from MAPEDIT.726 (2026-12-21)

The user: "we need better entrances for instances leading down. Actually I asked for ruins of a citadel - generate new model, if needed!" The first half is a general ask about entrances leading down: FEAT.224, not met by this one model.

## Carried over from MAPEDIT.932 (2026-12-21)

The user, 2026-11-17: "still, no ruins? Citadel?"

## Status 2026-12-23

Checked in the baked data of today: it looks met. layout_hand 4574 hand prop citadel_ruins (the fort model, 7.9 m), added after the complaint; way down is space:cellar-of-a-citadel. tests/test_specs_apply.py (hand line only) Owed: a picture after the next bake (picture mapedit672:4574:orbit:225:0.5:22).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
