---
id: "MAPEDIT.1130"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ced9f100e21d066f6c2f430808c33ce2"
requested_at: "2026-11-20T00:53:42Z"
covered_by: "FIX.797"
landed: "0b5f16233bb8 2026-12-19"
visual_proof: {"landed": "0b5f16233bb8 2026-12-19", "scope": "23ce62e5b8838c4cf0cdc69842e217d48f0ac8c53c26197450fa274ab129a1de", "cameras": [], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1130/2026-12-24-9581-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1130/2026-12-24-9581-play-south.png", "<keep>/finds/after-pictures/MAPEDIT.1130/2026-12-24-9581-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1130/2026-12-24-9581-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: two wooden medieval-style signboards on wooden posts stand in the field at room 9581 (9581-close), rectangular wooden-framed planks rather than modern rounded or squarish signs"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session during the rounds; applied to the later round's passes under the same instruction", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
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

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1130/2026-12-24-9581-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1130/2026-12-24-9581-play-south.png
- <keep>/finds/after-pictures/MAPEDIT.1130/2026-12-24-9581-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1130/2026-12-24-9581-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session during the rounds; applied to the later round's passes under the same instruction. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
