---
id: "MAPEDIT.350"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4dd33713a553ccec1493289eb0dcbe85"
requested_at: "2026-11-07T00:28:24Z"
landed: "369596246582 2026-12-21"
visual_proof: {"landed": "369596246582 2026-12-21", "scope": "00fe00d6d8258be0e5f62ef1fbe9f6e911958686604738e629afdc2492cf34ea", "cameras": [], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.350/2026-12-24-120256-play-east.png", "<keep>/finds/after-pictures/MAPEDIT.350/2026-12-24-120256-side-east.png", "<keep>/finds/after-pictures/MAPEDIT.350/2026-12-24-120256-overview.png", "<keep>/finds/after-pictures/MAPEDIT.350/2026-12-24-120256-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the east exit's stone portal is set against a rocky hill and a green hill rises behind it to the east (120256-play-east, 120256-side-east)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.350 — room east is named in the hill, but there is no hill to the east somehow

## Request and captured context

```json
{
  "context": {
    "current_room": "120256",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120256"
  },
  "created_at": "2026-11-07T00:28:24Z",
  "description": "room east is named in the hill, but there is no hill to the east somehow",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4dd33713a553ccec1493289eb0dcbe85",
  "rooms": [
    {
      "authored": {
        "centre": [
          222,
          -100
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
          222,
          -100,
          3.85529899597168
        ]
      },
      "key": "mume:15265321",
      "map_id": "120256",
      "mmapper_cell": [
        222,
        -100,
        0
      ],
      "name": "Boulder-covered Hilltops"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:28:29.875Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.376.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.376 (open); stays open until that fix lands.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open: block B7 (land heights, the planes solve) via FIX.376 (hill-named rooms on flat land), for the Caves session. Boulder-covered Hilltops 120256 has ways N, S, E, W; the hill east is the relief rule's.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Audit 2026-12-20

Moved misfiled `owner: FIX.376` (status `superseded`) out of `owner` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.350/2026-12-24-120256-play-east.png
- <keep>/finds/after-pictures/MAPEDIT.350/2026-12-24-120256-side-east.png
- <keep>/finds/after-pictures/MAPEDIT.350/2026-12-24-120256-overview.png
- <keep>/finds/after-pictures/MAPEDIT.350/2026-12-24-120256-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
