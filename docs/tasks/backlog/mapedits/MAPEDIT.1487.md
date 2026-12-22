---
id: "MAPEDIT.1487"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e4d52aafc393c3822916af66e1cc7653"
requested_at: "2026-12-19T23:36:46Z"
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare the home record and the selected renderer with the other legend homes."
deep_check: "Revisit 119462 at the reported camera and from adjacent rooms after exit and return. Sapo’s Smial is treated as a legend home and keeps a reachable west entrance from Hummock Lane."
verification: {"visual": "Show Sapo\u2019s Smial at 119462 as a furnished legend home embedded in the northern slope of Bree Hill. Show its west door from inside and the Hummock Lane approach with the same roof and grade."}
user_word: {"quote": "The 5 don't need a review, this was the review, close them", "day": "2026-12-21", "source": "Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778", "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# MAPEDIT.1487 — this is a legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "119462",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119462"
  },
  "created_at": "2026-12-19T23:36:46Z",
  "description": "this is a legendhome",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 52544,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.6,
      "looking_down_degrees": 43.3,
      "position": [
        3501.27,
        42.46,
        1111.99
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "e4d52aafc393c3822916af66e1cc7653",
  "rooms": [
    {
      "authored": {
        "centre": [
          245,
          -102
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          245,
          -102,
          0.89130437374115
        ]
      },
      "key": "mm:119462",
      "map_id": "119462",
      "mmapper_cell": [
        245,
        -101,
        0
      ],
      "name": "Sapo's Smial"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:36:52.697Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost straight north (heading 359.6°) and tilts down about 43° from a high vantage, with a 40° field of view. The viewed room is Sapo's Smial (map id 119462), a walled stone courtyard in Bree. The player is probably standing in it: a small dark figure with a glowing ring sits near the centre-left.

**2. What is drawn:**
- **Ground:** The courtyard floor is grey-brown cobblestone, lit warmly in the middle by a lamp glow. South of it, pale grey flagstone continues outside.
- **North (far) wall:** A low stone wall with an arched doorway (orange-lit) left of centre, a dark slot or window above it, and a wooden crate or box at the right end.
- **East (right) wall:** A stone wall with a lit lantern or torch at mid-height, and a dark green hedge column just outside it.
- **West (left) wall:** A stone wall with a railing or grille along its top.
- **South (near) edge:** Several grey stone steps step down from the courtyard to the pale ground. A dark signpost with a small sign stands at the south-east corner.
- **Outside:** A dirt road with dark wheel ruts runs north–south on the left. Half-timbered buildings with orange-tiled roofs sit to the north-west, east and south-east. Trees stand to the north.

**3. What looks wrong:** The request says only "this is a legendhome", which does not state what should change. I can't see any legend-home marker, label or tag in the 3D view, so I can't say what it should look like. The room's walls and floor look intact.

Also seen:
- A small yellow up-arrow floats above the pale ground near the bottom centre, below the steps. It may be a guide or exit marker rather than scenery.
- The signpost and crate are dark and hard to read at this lighting.

**4. Likely target:** Sapo's Smial (119462), since it is both the current and viewed room. I'm fairly confident about the room, but not about what "legendhome" means.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Sapo’s Smial is treated as a legend home and keeps a reachable west entrance from Hummock Lane.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype, pending review. 119462 is flagged as a home. See <storage>/bree-slope1/1487.png for the dark interior and 1488.png for the hillside exterior. The west door works from both sides in the offline test. Legend home appearance still needs acceptance.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1487.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Use the 119462 west return in bree_houses_probe.gd and inspect the legend home treatment separately. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

The landed world marks 119462 as home, roofed, look_sky underground. The ordinary timber plan alone cannot establish what is drawn. Check the hillside roof, single door and facing from Hummock Lane in both directions.

## Note 2026-12-21

User believes this was already fixed in earlier screenshots. Rechecked evidence under storage/. bree-slope1/1487.png and bree-night1/smial.png show the interior. Home record present. offline.log 119462 west shows a single leaf, 0 hits open, 39 closed. The separate Bree-hill change is outside this ticket. Treat as verification only unless concrete contrary evidence emerges. Pending independent review.

## Note 2026-12-21

Accepted by the user, 2026-12-21 16:21 CET, in the Codex House Kit chat: "The 5 don't need a review, this was the review, close them" (1484, 1485, 1487, 1489, 1513). No further review or user look is due; this replaces "Pending independent review" above. The status stays open only because tools/accept.py apply refuses a done status without a review record (task_index.py set_status, ADR 0371).

## Closed by the user, 2026-12-21

> The 5 don't need a review, this was the review, close them

Source: Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778. Recorded by de1f7735-7aa1-43a8-b8e6-bbcdf0609d17.
