---
id: "MAPEDIT.175"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e1ac64a184530442944cddb27880d6ad"
requested_at: "2026-10-31T11:45:18Z"
closed: "2026-12-17"
---

# MAPEDIT.175 — the same, mrequest stalagmites here are carved into statues. check all blue mountains rooms for prop

## Request and captured context

```json
{
  "context": {
    "current_room": "25",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "25"
  },
  "created_at": "2026-10-31T11:45:18Z",
  "description": "the same, mrequest stalagmites here are carved into statues. check all blue mountains rooms for proper props reading!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e1ac64a184530442944cddb27880d6ad",
  "rooms": [
    {
      "authored": {
        "centre": [
          32.0,
          -40.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          32.0,
          -40.0,
          -2.0
        ]
      },
      "key": "fp:78efe246a38f",
      "map_id": "25",
      "mmapper_cell": [
        32,
        -36,
        0
      ],
      "name": "Felak Mahal"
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

Props: FEAT.61 (Blue Mountains props); the check of every Blue Mountains room's props is its scope.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.61.

## Outcome 2026-12-01

Checked on main 2026-12-01 (Blue Mountains session): Felak Mahal 25 has the carved Mahal stalagmite statues (landed s1130k, FEAT.285 dressing pass; picture storage/bm-halls/cap-me1/me175-25-eyes.png); every Blue Mountains room's props were read again in that pass (118 room cards, storage/bm-halls/dress-1130/rooms.json). Done.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Closed 2026-12-17 (oldest-ticket audit)

Done: the request (Felak Mahal's stalagmites carved into statues; every Blue Mountains room's props read again) is met on main. Evidence: the `mahal_stalagmite` prop rule (data/props/rules.json, piece `bmh_mahal_stalagmite`, kit data/props/meshy_kits/bm-halls-1130.json) with by-hand `mahal_stalagmite` lines in data/overlays/readings.json (FEAT.285 curator pass, first in aed458f614 and baked in 0879af7032); the 2026-12-01 outcome above names the picture (storage/bm-halls/cap-me1/me175-25-eyes.png) and the 118 re-read room cards. No branch in flight; no user look was asked in the words.
