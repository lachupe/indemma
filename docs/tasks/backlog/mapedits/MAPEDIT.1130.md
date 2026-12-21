---
id: "MAPEDIT.1130"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ced9f100e21d066f6c2f430808c33ce2"
requested_at: "2026-11-20T00:53:42Z"
covered_by: "FIX.797"
landed: "0b5f16233bb8 2026-12-19"
stage: "shots"
stage_note: "landed 2026-12-19: its rooms changed in the package of FIX.797 (tied feed); next: tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# MAPEDIT.1130 — we had a ticket and started working on the actual midieval signs and billboards and posts. We shall 

## Request and captured context

```json
{
  "context": {
    "current_room": "9581",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9581"
  },
  "created_at": "2026-11-20T00:53:42Z",
  "description": "we had a ticket and started working on the actual midieval signs and billboards and posts. We shall not use this modern rounded or squarish signs",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ced9f100e21d066f6c2f430808c33ce2",
  "rooms": [
    {
      "authored": {
        "centre": [
          501,
          -66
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
          501,
          -66,
          2.07370924949646
        ]
      },
      "key": "mume:11902528",
      "map_id": "9581",
      "mmapper_cell": [
        501,
        -66,
        0
      ],
      "name": "Grazed Field"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:54:03.115Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> I do not understand. How can you place this ticket into the solved list. All, absolutely all signs in the whole game use the modern turned square symbol. No sign of the midieval signs. Fable list

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Model plan (2026-12-11)

- Thing: `prop:sign-board-wall (ks2_sign_board_wall), prop:sign-hanging-bracket (ks2_sign_hanging_bracket), rustic_signpost, rustic_signpost_boards, rustic_signpost_two_arms, single_signboard_rustic (all installed)`
- Classification: READY
- Place: map room 9581 Grazed Field (Northern Anduin Vale) and every sign (about 970 rooms name a sign)
- Culture: neutral (medieval signs and posts of Men)
- Tone: plain weathered oak, muted, old
- Existing models checked: assets.py find sign: seven medieval sign pieces installed, drawn by nothing or by the notice kind; FIX.797 step 6 gives sign_trade its rule (ks2_sign_board_wall / hanging bracket)
- Verdict: READY: the models exist; the user sees only the modern turned square sign, so the rule must draw them (FIX.797). No new row.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1362 (Every sign in the game is a modern diamond board: use the installed medieval sign models), and this ticket waits for it.
