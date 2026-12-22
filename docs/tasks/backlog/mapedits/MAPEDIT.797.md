---
id: "MAPEDIT.797"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "33099e584bb32b235001a2eaa0c232dc"
requested_at: "2026-11-15T00:01:47Z"
closed: "2026-12-12"
---

# MAPEDIT.797 — fix this dwarven archway sinking issue. Walls are placed OK but the archways drop a storey or so

## Request and captured context

```json
{
  "context": {
    "current_room": "97311",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97311"
  },
  "created_at": "2026-11-15T00:01:47Z",
  "description": "fix this dwarven archway sinking issue. Walls are placed OK but the archways drop a storey or so",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "33099e584bb32b235001a2eaa0c232dc",
  "rooms": [
    {
      "authored": {
        "centre": [
          24,
          -42
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          24,
          -42,
          -0.326086938381195
        ]
      },
      "key": "fp:c4a5d555402a",
      "map_id": "97311",
      "mmapper_cell": [
        23,
        -40,
        0
      ],
      "name": "Dum Khazdul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:01:52.576Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-12-01

Checked on main 2026-12-01 (Blue Mountains session; the user asleep, decided by the coordinator's instruction): the archway on 97311's east side stands on the floor, no storey drop (picture storage/bm-halls/cap-me1/me797-97311-orbit.png). Done. What is left is a lone archway on an open side with no wall: the class FIX.597, not this ticket.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
