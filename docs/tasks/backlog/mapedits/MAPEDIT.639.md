---
id: "MAPEDIT.639"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "96d5735e8be6edeedaf2fd90de683bcc"
requested_at: "2026-11-13T20:12:13Z"
closed: "2026-11-20"
---

# MAPEDIT.639 — should be an instance, probably. does not look like a shelter at the moment, more like a platform

## Request and captured context

```json
{
  "context": {
    "current_room": "118148",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118148"
  },
  "created_at": "2026-11-13T20:12:13Z",
  "description": "should be an instance, probably. does not look like a shelter at the moment, more like a platform",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "96d5735e8be6edeedaf2fd90de683bcc",
  "rooms": [
    {
      "authored": {
        "centre": [
          218.0,
          -75.0
        ],
        "frame": "space:crude-shelter",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          219.0,
          -75.0,
          2.17393469810486
        ]
      },
      "key": "mume:11738182",
      "map_id": "118148",
      "mmapper_cell": [
        218,
        -75,
        -1
      ],
      "name": "Crude Shelter"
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

The Crude Shelter 118148 is an instance entered east from Dense Forest 118143, not a miniature (which drew its one room as a platform); its way in is a house (MAPEDIT.640). Undo: drop the space entry space:crude-shelter from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> You placed a 2 storey building where a "shelter of leaning trunks" was expected.
> We need an extra pass - if there is something mentioning "a nest" or "a shelter" or anything at all similar, may be giving direction and there there is a small place in this direction, which is exactly THAT (nest, shelter etc) then this is not a prop in the room, but special icon, entrance and instance.

Model request: `building:shelter-leaning-logs-woodsman` (stand-in made_hut_lean_to, new model P1) in docs/model-requests.md (2026-11-15)
## Outcome (redo) 2026-11-14 (branch mapedit/accept-redo-arch)

Class fix, small: a place entered from a wood whose rooms' names say a shelter, a lean-to, a wigwam (data/vocab/room_words.json layout_placement.SHELTER_WORDS) is drawn as a lean-to of trunks: LayoutPlacement.forest_variant() gives the forest way-in its new variant lean_to before any other (whatever the place's terrain: a shelter's room is INDOORS), and PortalIcon.build_lean_to() draws 18 slim trunks from a ring on the ground leaning together to a point, a gap and a dark opening towards the front room ("dozens of slim, downed trunks are organised in a wide circle with their tops leaning against each other and forming a primitive shelter", 118143). The Crude Shelter's space now has the hand icon thicket (not house), so it takes that look. Not done: the wider pass the user describes (a nest or shelter named by a room's words in a direction, the small place there made an instance with its own icon, where today it is a prop or a room): it is a rule over the readings and the instance rules, bigger than this redo; proposed as a ticket. Drawing only: no land, heights or water change. Undo: set the space's icon back to house in tools/place_by_hand/hand_20261114_fornost_road.json and apply it; revert the SHELTER_WORDS / lean_to change. Visual acceptance: pending (the package bake).

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Only the inside of 118148 is captured (a plank-walled room); the lean-to way in from the wood cannot be seen.

Look at: capture the way in from 118143

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.639/118148-play-north.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.639/118148-play-south.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.639/118148-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.639/118148-close.png

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already held (space:crude-shelter instance, lean-to way in from Dense Forest 118143, spec hand_20261114_fornost_road.json); the verifier's picture missed the way in: capture from 118143. No edit. Visual acceptance: pending.
