---
id: "MAPEDIT.1263"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "befb16b1d65eef873d57b039b2f359bc"
requested_at: "2026-11-28T00:29:10Z"
covered_by: "FIX.791"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1263 — this room should be 1w, then the exit down may be a slope or stair going D E

## Request and captured context

```json
{
  "context": {
    "current_room": "119261",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119261"
  },
  "created_at": "2026-11-28T00:29:10Z",
  "description": "this room should be 1w, then the exit down may be a slope or stair going D E",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "befb16b1d65eef873d57b039b2f359bc",
  "rooms": [
    {
      "authored": {
        "centre": [
          380,
          -126
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          380,
          -126,
          -3
        ]
      },
      "key": "mume:8796098",
      "map_id": "119261",
      "mmapper_cell": [
        379,
        -126,
        0
      ],
      "name": "Dark, Cramped Cavern"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:29:19.799Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/troll-caves-1129, spec tools/place_by_hand/hand_20261129_troll_caves.json (one spec for the batch; not applied to layout_hand.json on the branch: its lines take over 2026-11-24 lines of abr-troll-caverns, so the integrator applies it with --force). No bake: shows after the coordinator's landing bake. Done. Dark, Cramped Cavern 119261 one cell west, (380,-126) to (379,-126), against Low Roofed Tunnel 118903; Low-ceilinged Tunnel 119256 stays at (380,-126) one storey down, so the way down is a narrow stair in the lower room (ADR 0098), going down toward the east. Undo: drop the line(s) from the spec and apply again. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/troll-caves-1129@f8cf87f2d, spec tools/place_by_hand/hand_20261129_troll_caves.json, applied by the integrator with --force (takes 2026-11-24 abr-troll-caverns lines); space_dump --all over the spec's lines --against the base moves only the 11 batch rooms (0 stale, 0 warnings, no clash); tests/test_specs_apply.py and tests/test_hand_layers.py OK; waits for the coordinator's landing bake.
Track: FEAT.272 (ways up and down, 2026-11-29)

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Room moved, but the slope is missing

## Root cause (2026-12-02)

Covered by FIX.791.
Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. ways now hold ground stairs, rise 4.6 over 6 m (FIX.795 done, after the rejection) Owed: a picture after the next bake (119256:side:west and 119261:orbit:90:0.9:24).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
