---
id: "MAPEDIT.505"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "589f9ed937b53f98cd6417ad88f4bce5"
requested_at: "2026-11-07T17:40:42Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.505 — what are this green stones to the north in this room? Why so acid green?

## Request and captured context

```json
{
  "context": {
    "current_room": "5323",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5323"
  },
  "created_at": "2026-11-07T17:40:42Z",
  "description": "what are this green stones to the north in this room? Why so acid green?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "589f9ed937b53f98cd6417ad88f4bce5",
  "rooms": [
    {
      "authored": {
        "centre": [
          286.0,
          -74.0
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
          286.0,
          -74.0,
          0.858738124370575
        ]
      },
      "key": "mume:16695075",
      "map_id": "5323",
      "mmapper_cell": [
        286,
        -74,
        0
      ],
      "name": "A Circle of Trees"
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

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Looked (main 6ff034652; picture t505-5323.png): no acid green stones north of A Circle of Trees 5323 on current main (grey boulders and the same flat-topped rock blocks on the hill as MAPEDIT.502). Likely gone with the muted rock colours; stays for the verifier's picture. Not a ground bump.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Status 2026-12-23

Checked in the baked data of today: it looks met. all 49 pieces on 5323 north are rock/scree/stone/tuft with grey-brown rgb; none green. Ground paint not checked. guard: none Owed: a picture after the next bake (close on picture).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
