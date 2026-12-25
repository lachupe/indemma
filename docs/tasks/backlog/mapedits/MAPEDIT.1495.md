---
id: "MAPEDIT.1495"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "744068ae93557028f3e3b1efd5ad2f13"
requested_at: "2026-12-19T23:44:18Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Trace the gate and south connection to 3373."
deep_check: "Revisit 3855 at the reported camera and from adjacent rooms after exit and return. The south way reads clearly and works in both directions. Preserve the exterior entrance."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "7c4a451e-0873-4d92-a545-1ee16629f816", "House Kit", "House kit", "Mapedits", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "75eaca60e239 2026-12-25"
landed_work: "7b89bb9e8399"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1495 — Exit south is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "3855",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3855"
  },
  "created_at": "2026-12-19T23:44:18Z",
  "description": "Exit south is missing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 162986,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.5,
      "looking_down_degrees": 57,
      "position": [
        3056.32,
        56.91,
        -312.5
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "744068ae93557028f3e3b1efd5ad2f13",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -13
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          217,
          -13,
          0
        ]
      },
      "key": "mume:2205711",
      "map_id": "3855",
      "mmapper_cell": [
        217,
        -13,
        0
      ],
      "name": "Under the Wall, between the Gates"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:44:23.804Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost straight north (heading 359.5°), tilted about 57° down, at height ~57. The viewed room is 3855, "Under the Wall, between the Gates". It is the cobbled courtyard in the centre-left of the picture, between the stone wall pieces.

**2. What is drawn (relative to the viewed room):**
- **Ground:** Cobblestone floor in warm grey-brown. Outside the walls to the south is flat olive-grey terrain.
- **North:** A pale stone wall with a small square opening or window near its middle. Beyond it, a larger cobbled street.
- **West:** A stone wall with a crenellated top, running left and out of frame. Beyond it, a dark building.
- **East:** A stone wall separating the room from a neighbouring room with a wooden plank floor. That room holds a dark pot or cauldron, dark small props and an arrow marker.
- **South:** The wall stops. Two stone wall stubs stand either side of a gap of about 85 px. The cobbled floor runs straight through the gap onto the olive ground. A small dark round object sits on the floor near the gap's centre-left.
- **Other:** A dark, irregular grey-brown shape covers the lower-left terrain, with blue-grey edges that may be water.

**3. What looks wrong against the request ("Exit south is missing"):**
- The south side of 3855, centre-bottom of the picture (about x 790–875, y 585–630), is open. The floor continues outward with no door, arch or wall. The 3D view therefore shows a passage where the request says the exit is missing. If the south exit is absent from the map data, the mismatch is between the model and the data, not in the model itself.
- Also seen: a small arrow marker stands inside the eastern wooden room (about x 1162, y 428), not in the viewed room. A second arrow sits at top-left (about x 298, y 92). Arrows standing for exits are shown here, which may be the exits themselves.
- Also seen: the large dark grey-brown shape in the lower-left looks like a floating or unfinished terrain piece.

**4. Likely target:** Room 3855 ("Under the Wall, between the Gates", map id 3855), its south exit. Confidence is high that the viewed room is 3855, since it is the only captured room. Confidence that the gap in the south wall is the exit in question is moderate; it is inferred from the picture, not from any label or data.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The south way reads clearly and works in both directions. Preserve the exterior entrance.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1495.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype gate travel passed 76 checks in kit-foot-1220. Preserve the existing exterior at 3373 and confirm the inside grille lifts at 3855. Keep individual visual acceptance pending.

## Verification 2026-12-22: failed

The landing 89cca6448a11 names it in a `Fixes:` trailer, but its rooms (3855) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1495): an unchanged room cannot pass, so it is open again.

## Outcome 2026-12-24: met

On main since 2026-12-20 (a856f63bc9, 8ca39e838a): the lifting grille stands in the south gate. The later landing only named it. Needs a picture: 3855 south.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
