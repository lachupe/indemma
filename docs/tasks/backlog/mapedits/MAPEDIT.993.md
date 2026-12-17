---
id: "MAPEDIT.993"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "41a81a747e470bb4a60474f252a26c73"
requested_at: "2026-11-18T22:05:44Z"
landed: "c808784a56b8 2026-12-15"
asked_user: "2026-12-16 c808784a56b8 6775a6d08a459dd2 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.993 — i think we need special models for this towers. there are a few around this place

## Request and captured context

```json
{
  "context": {
    "current_room": "115505",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115505"
  },
  "created_at": "2026-11-18T22:05:44Z",
  "description": "i think we need special models for this towers. there are a few around this place",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "41a81a747e470bb4a60474f252a26c73",
  "rooms": [
    {
      "authored": {
        "centre": [
          515,
          -166
        ],
        "frame": "space:trail-in-the-camp",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:trail-in-the-camp",
        "position": [
          515,
          -166,
          0
        ]
      },
      "key": "mume:10551803",
      "map_id": "115505",
      "mmapper_cell": [
        515,
        -166,
        0
      ],
      "name": "Under a Guard Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:05:49.306Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Model plan (2026-12-11)

- Thing: `building:orc-corner-guard-tower-stairs (installed and placed at 115505 and 115525, piece icons_orc_guard_tower_stairs)`
- Classification: READY
- Place: map room 115505 Under a Guard Tower and its neighbours (Southern Mirkwood: 115525 Under a Wooden Guard Tower; further tower rooms 115506, 115518, 116615 are other shapes)
- Culture: orcish (Morgundul camp, Southern Mirkwood)
- Tone: grim, charred timber, crude
- Existing models checked: request list row building:orc-corner-guard-tower-stairs (placed 2026-11-23), building:trail-in-the-camp-gem; not checked in keep/
- Verdict: READY/FIT: the special tower model exists and is placed on two rooms. If more tower variants are wanted (a high or broad guard tower, 115518 and 116615), decide after a capture; no row now.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.
