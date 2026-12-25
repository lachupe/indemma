---
id: "MAPEDIT.860"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7f606cb9ece414e8d8a64ee26a2fcfee"
requested_at: "2026-11-16T21:02:41Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.860 — west rooms flicker like hell.This probably shouild not be a miniature

## Request and captured context

```json
{
  "context": {
    "current_room": "105219",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105219"
  },
  "created_at": "2026-11-16T21:02:41Z",
  "description": "west rooms flicker like hell.This probably  shouild not be a miniature",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7f606cb9ece414e8d8a64ee26a2fcfee",
  "rooms": [
    {
      "authored": {
        "centre": [
          395,
          -5
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          394,
          -19,
          0
        ]
      },
      "key": "mume:8138978",
      "map_id": "105219",
      "mmapper_cell": [
        395,
        -5,
        0
      ],
      "name": "White Platform with a Pavilion"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:02:46.291Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Not fixed on mapedit/batch-854: the legend homes 861-873 take their rooms out of the Northern Entrance miniature (several shared cells there, likely the flicker: High Garden with two bridges, Winding Building with Sylvari's House), so check the flicker after the landing. Making it no miniature (geo normalise) was refused by the schema writer ("Invalid value for 'portals'" on a nested legend home) and needs a hand layout of its bridges and tower storeys; its ways to the Graceful Archway and Hunter's Guild stay jumps.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): read, not edited. The legend homes 861-873 (batch 854) took their rooms out of the Northern Entrance miniature, removing the shared cells that most likely flickered; the change landed after the ticket. Left 2026-11-19: check the flicker in the landed build first; drawing the west rooms as no miniature needs a hand layout of its bridges and tower storeys (geo normalise was refused by the schema on a nested legend home), a larger round than this pack. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> All rooms around flicker actually

FIX.525, 2026-11-20: not closed by it. No bridge stands among the rooms round 105219; the probe (tools/deck_surfaces_probe.gd) finds
props lying flush with the floor there (flower beds' ground patches, the fountain's and pool's bases, door leaf sills, the chessboard's
squares): filed as FIX.571.

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Map-edit package 2026-12-21

A fresh picture comes first. FIX.571 (props flush with the floor) was closed on 2026-12-11 by the user's bulk close, without a picture of 105219 from two angles. If that picture still flickers, reopen FIX.571.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. still one miniature (ADR 0406 keeps one instance); FIX.571 closed without a picture Owed: a picture after the next bake (two angles: 105219:orbit:0:0.7:30 and :orbit:90:0.7:30; reopen FIX.571 if it flickers).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
