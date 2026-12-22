---
id: "MAPEDIT.1012"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a5abb686aa6d65b82df3508a30719424"
requested_at: "2026-11-18T23:30:14Z"
landed: "0b5f16233bb8 2026-12-19"
superseded_by: "MAPEDIT.1467"
closed: "2026-12-21"
---

# MAPEDIT.1012 — east is a FORTRESS, not a village

## Request and captured context

```json
{
  "context": {
    "current_room": "9096",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9096"
  },
  "created_at": "2026-11-18T23:30:14Z",
  "description": "east is a FORTRESS, not a village",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a5abb686aa6d65b82df3508a30719424",
  "rooms": [
    {
      "authored": {
        "centre": [
          479,
          -58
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
          479,
          -58,
          2.44055700302124
        ]
      },
      "key": "mume:13454619",
      "map_id": "9096",
      "mmapper_cell": [
        479,
        -58,
        0
      ],
      "name": "Smelly Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:30:20.046Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): space:a-flooded-escape-tunnel (the orc outpost: Fortress in the Plains 9180, barracks, watchtower, the flooded escape tunnel) is a hand instance entered east from Smelly Plains 9096, drawn as a tower against 9096's east side (portal 479.3125,-58, 0.375 x 0.5), not a village or the rules' cave. Spec tools/place_by_hand/hand_20261119_anduin_vales.json. Undo: drop the space entry from the spec and apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> noep, still not a fortress, check rendering rules for icons

Capture rooms: 9096, 1012

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> East of 9096 is a lone white round tower in a small ruined enclosure, not a fortress.

Look at: 9096 east icon/miniature from the play and overview views

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1012/9096-play-east.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1012/9096-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.1012/9096-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-21 by MAPEDIT.1467

The Moria West Gate tower east of 9096; the user's words of 2026-12-17 govern. Audit 2026-12-21, reviewed by Fable.
