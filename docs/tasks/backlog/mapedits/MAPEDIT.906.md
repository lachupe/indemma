---
id: "MAPEDIT.906"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e55f98bc2dc1fff0c8a8e083e435e488"
requested_at: "2026-11-17T13:37:52Z"
landed: "0b5f16233bb8 2026-12-19"
visual_proof: {"landed": "0b5f16233bb8 2026-12-19", "scope": "582642016d2f373920b4629ea64d9c59da3c89332e4c942d9b9d9bdeb9acc887", "cameras": [], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.906/2026-12-24-21821-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.906/2026-12-24-21821-play-south.png", "<keep>/finds/after-pictures/MAPEDIT.906/2026-12-24-21821-overview.png", "<keep>/finds/after-pictures/MAPEDIT.906/2026-12-24-21821-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the city icon at the centre of room 21821 is a detailed walled circular grove city with pale trees, gate and fence, seen in 21821-play-north and 21821-close, and from the south in 21821-play-south and as the pale central marker in 21821-overview"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.906 — a better, much better icon of the city is needed!

## Request and captured context

```json
{
  "context": {
    "current_room": "21821",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21821"
  },
  "created_at": "2026-11-17T13:37:52Z",
  "description": "a better, much better icon of the city is needed!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e55f98bc2dc1fff0c8a8e083e435e488",
  "rooms": [
    {
      "authored": {
        "centre": [
          440,
          -158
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
          440,
          -158,
          1.86650812625885
        ]
      },
      "key": "mume:10036531",
      "map_id": "21821",
      "mmapper_cell": [
        440,
        -158,
        0
      ],
      "name": "End of a Forest Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T13:38:02.472Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Capture rooms: 21821

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261118_lorien_room.json

## Model plan (2026-12-11)

- Thing: `icon:caras-galadhon-city (installed and placed at 21821 north, piece icons_caras_galadhon_city, 14,695 triangles)`
- Classification: READY
- Place: map room 21821 End of a Forest Road (Lorien), north: Caras Galadhon seen from its road
- Culture: elvish (Galadhrim / Lorien, silvan)
- Tone: luminous, sacred, green-gold, quiet
- Existing models checked: request list row icon:caras-galadhon-city (placed 2026-11-17, looked at in stills: good against its picture); hand spec hand_20261118_lorien_room.json on main; not checked in keep/
- Verdict: READY/placed: a better icon was made and placed after the user asked. Judge the placed look first (FIX.797 verification). If the user still finds it poor, that is a place-study-first request for a new gem model of the city, to be asked then (not a row now).
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.906/2026-12-24-21821-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.906/2026-12-24-21821-play-south.png
- <keep>/finds/after-pictures/MAPEDIT.906/2026-12-24-21821-overview.png
- <keep>/finds/after-pictures/MAPEDIT.906/2026-12-24-21821-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
