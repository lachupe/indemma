---
id: "MAPEDIT.180"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a0112c2c22a87ee102455d5abec11486"
requested_at: "2026-10-31T11:56:40Z"
closed: "2026-12-12"
---

# MAPEDIT.180 — south is a wall with an archway. What happened to the exits and openings work? This should be a wall

## Request and captured context

```json
{
  "context": {
    "current_room": "39",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "39"
  },
  "created_at": "2026-10-31T11:56:40Z",
  "description": "south is a wall with an archway. What happened to the exits and openings work? This should be a wall with an archway in it, not just lone standing archway",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a0112c2c22a87ee102455d5abec11486",
  "rooms": [
    {
      "authored": {
        "centre": [
          26.0,
          -47.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          26.0,
          -47.0,
          0.0
        ]
      },
      "key": "mume:8855258",
      "map_id": "39",
      "mmapper_cell": [
        26,
        -47,
        0
      ],
      "name": "Trader's Way"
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

The wall with an archway is FEAT.97 / FEAT.141 (exits and openings).

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.97/FEAT.141.

## Outcome 2026-12-01

Checked on main 2026-12-01 (Blue Mountains session): Trader's Way 39's south side is a wall with an opening between columns, not a lone archway (picture storage/bm-halls/cap-me1/me180-39-s.png). Done.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
