---
id: "MAPEDIT.726"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "624c51106a46bee175795886a5dc0ddf"
requested_at: "2026-11-14T15:57:26Z"
superseded_by: "MAPEDIT.672"
closed: "2026-12-21"
---

# MAPEDIT.726 — we need better entrances for instances leading down. Actually I asked for ruins of a citadel - gener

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
  "created_at": "2026-11-14T15:57:26Z",
  "description": "we need better entrances for instances leading down. Actually I asked for ruins of a citadel - generate new model, if needed!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "624c51106a46bee175795886a5dc0ddf",
  "rooms": [
    {
      "authored": {
        "centre": [
          234,
          -81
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
          234,
          -81,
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
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:57:37.487Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Model request: `building:numenorean-fort-ruined` (requested, P2) in docs/model-requests.md (2026-11-15)

See also (ticket cleanup 2026-12-01): MAPEDIT.672 (this should be ruins of a citadel) and MAPEDIT.932 (still, no ruins? Citadel?, a later re-report). Same room, related ask: the verifier judges them together.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Superseded 2026-12-21 by MAPEDIT.672

Same ruin, room 4574. Audit 2026-12-21, reviewed by Fable.
