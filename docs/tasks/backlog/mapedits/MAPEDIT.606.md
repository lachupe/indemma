---
id: "MAPEDIT.606"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "06927c30b324d6e82236bc87a9a87d67"
requested_at: "2026-11-13T19:12:48Z"
closed: "2026-11-20"
---

# MAPEDIT.606 — proper entrnce is missing, to the south

## Request and captured context

```json
{
  "context": {
    "current_room": "116709",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116709"
  },
  "created_at": "2026-11-13T19:12:48Z",
  "description": "proper entrnce is missing, to the south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "06927c30b324d6e82236bc87a9a87d67",
  "rooms": [
    {
      "authored": {
        "centre": [
          213.0,
          -28.0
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
          213.0,
          -28.0,
          2.8074049949646
        ]
      },
      "key": "mume:1091054",
      "map_id": "116709",
      "mmapper_cell": [
        213,
        -28,
        0
      ],
      "name": "Verdant Basin under Grey Cliffs"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

The Tunnel of Sticky Webs is an instance whose way in stands against the south side of Verdant Basin under Grey Cliffs 116709 (213,-28.375; 0.375 by 0.25 of a cell), under the overhang the basin's words name, and its look is a fissure (a hand site in data/overlays/instances_hand.json, mouth fissure, set into the cliff). Undo: drop the space entry space:tunnel-of-sticky-webs from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again; drop the row space:tunnel-of-sticky-webs from data/overlays/instances_hand.json. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, acc1127.json):

> no entrance yet

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: no entrance yet. On the south side of 116709 there is only a small broken stone arch stub among boulders, its opening blocked by a grey boulder, no dark opening, and not set into the cliff as a fissure.

Look at: room 116709 south side: 116709-side-south.png, 116709-close.png

Pictures:
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.606/116709-play-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.606/116709-side-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.606/116709-overview.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.606/116709-close.png

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Left 2026-11-19: needs code: the hand data is in (instances_hand space:tunnel-of-sticky-webs, mouth fissure set into the cliff, 2026-11-14) but the bake draws a boulder-blocked arch stub; the fissure mouth must be drawn by the entrance code (FEAT.224). No hand edit can change it.
