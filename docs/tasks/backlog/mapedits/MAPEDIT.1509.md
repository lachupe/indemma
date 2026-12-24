---
id: "MAPEDIT.1509"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d6c0479ddaea7a8c85ef13627e401dda"
requested_at: "2026-12-19T23:51:46Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check available depth, adjoining plots and the absence of a north way."
deep_check: "Revisit 11504 at the reported camera and from adjacent rooms after exit and return. A north frontage fits the street without inventing a north exit or blocking real ways."
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1509 — Add a house N?

## Request and captured context

```json
{
  "context": {
    "current_room": "11504",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11504"
  },
  "created_at": "2026-12-19T23:51:46Z",
  "description": "Add a house N?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 294410,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3021,
        39.64,
        2629.82
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "d6c0479ddaea7a8c85ef13627e401dda",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -197
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          215,
          -197,
          0
        ]
      },
      "key": "mume:3061762",
      "map_id": "11504",
      "mmapper_cell": [
        215,
        -198,
        0
      ],
      "name": "The Sharp Knife Alley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:51:53.409Z"
  }
}
```

## What the picture shows

**View:** The camera stands high above the plaza, looking north (heading 0) and tilted about 46° down, with a 40° field of view. The viewed room is 11504, "The Sharp Knife Alley", at display position (215, -197, 0). The player most likely stands near the centre of the picture, on the open paving by the small figure, but this is a guess.

**What is drawn:**
- **Ground:** Pale sandy-grey cobblestone paving covers most of the view. Beyond the walls, the surrounding ground is flat olive-grey with no detail.
- **Centre-left:** A square sunken basin with an olive-grey floor and a cobble rim, with a small dark object inside. A second, similar basin sits to its right, in the centre of the view.
- **Top centre:** The rim of another basin runs along the top edge of the picture.
- **Top left:** A pale stone wall segment with a square pillar at its end.
- **Bottom centre:** A small wooden frame with a crossbeam over a stone base, probably a well or post.
- **Bottom centre:** A small dark figure or statue stands on the paving, with a faint glow at its base.
- **Bottom edge:** A long crenellated stone wall runs across the full width. It is the nearest boundary, to the south.
- **Right edge:** A stone wall runs north-south down the east side, with a corner tower at lower right.
- **Top right:** A building with a grey slate roof and pale walls, behind a crenellated wall. It sits to the north-east.

**What looks wrong against the request:** The request asks for a house to the north. The area directly north of the centre holds only paving and a basin rim, with no house visible in that direction. The only building is the slate-roofed one to the north-east. The picture does not show whether a house already exists in the room to the north.

**Also seen:** Some small stray objects lie on the paving, including a dark item at the lower left of the centre and a small mark near the left basin. The wall segment at top left appears detached from the wall beside it.

**Likely pieces:** The request most likely points at the open paved area north of room 11504, between the centre basins and the top edge. I am moderately confident (about 60%) of this, because the picture does not show room ids or labels. I cannot match any other captured room to the picture.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- A north frontage fits the street without inventing a north exit or blocking real ways.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1509.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype f3cccc6262 fits sealed frontages on dry plots. Confirm the north facade leaves the existing routes clear and has no invented exit. Keep individual visual acceptance pending.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
