---
id: "MAPEDIT.1472"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f17633854eb404803dd5e32a1cccd2bb"
requested_at: "2026-12-17T21:15:31Z"
verification: {"visual": "Full-size stable 11534 on piers above 11593, street 11525 intact and swimmer visible"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "5749931cb6ca 2026-12-21"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1472 — Cant see myself below the house above. 1 its a bug with the disappearing storeys. 2 actually make th

## Request and captured context

```json
{
  "context": {
    "current_room": "11593",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11593"
  },
  "created_at": "2026-12-17T21:15:31Z",
  "description": "Cant see myself below the house above. 1 its a bug with the disappearing storeys. 2 actually make this house above smaller? It cannot just fly above the river, so it has to be squeezed into the southern room, i guess",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 241502,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 29.2,
      "looking_down_degrees": 45.5,
      "position": [
        3003.38,
        39.15,
        2545.87
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f17633854eb404803dd5e32a1cccd2bb",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          215,
          -192,
          -1
        ]
      },
      "key": "mume:3212914",
      "map_id": "11593",
      "mmapper_cell": [
        220,
        -200,
        0
      ],
      "name": "The Greyflood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:15:38.172Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks down at about 45° from high above the scene, heading about 29° (north-north-east, slightly east of north; north is up on the map). The viewed room is The Greyflood (map id 11593). The camera position does not obviously match the room's display position, so the exact standing room is uncertain.

**2. What is drawn:**
- **Ground:** Grey cobblestone covers most of the picture, with a lighter paved area at bottom left.
- **Water:** A teal river runs along the left and bottom, with a thinner channel at top right and another under the wooden walkway in the centre.
- **Courtyard (centre):** A walled square with a sand floor and scattered rounded bushes or rocks. A brown wooden door is in its south-east wall.
- **Walkways:** Two plank bridges of brown wood cross the water. One runs diagonally from the upper centre down to the courtyard's east side. A brown wooden deck runs along the north of the courtyard.
- **Buildings:** Three hipped-roof houses with white-grey stone walls: one with a dark grey roof at upper centre, one brown-roofed at upper left, and one brown-roofed at upper right. A larger dark-roofed building sits at the right edge, with a black gap under its eave.
- **Props:** Rock borders along the water edges, and a grey stair or grate at bottom left over the water.
- **Markers:** Small arrow glyphs at roughly upper left, lower left, and right centre.

**3. What looks wrong against the request:**
- The upper-right brown-roofed house extends its base out over the teal water, so it appears to hover over the river. The request wants it squeezed into the southern room instead.
- The dark-roofed house at the right edge shows a black void beneath its eave. This fits the reported disappearing storeys, and the player's avatar is hidden there.

Also seen: the small arrow glyphs look like exit markers on the ground; the lower-left grey steps sit on water, and the wall corners at the courtyard join unevenly.

**4. Likely pieces:** The river-spanning house at upper right and the black-gapped dark-roofed house at right edge, both in or near The Greyflood (11593). Confidence is moderate, since the picture does not show room ids and the camera position is uncertain.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Split 2026-12-17

The bug half ("1 its a bug with the disappearing storeys") is held by FIX.1247 (storeys: the one below tears the upper room,
the one above hides the figure); this ticket keeps the squeeze of the house above (point 2).

## Acceptance

User, 2026-12-20, after viewing the House Kit prototype, superseding the move south in 0a09419d7406

> The way you placed stable is ok, btw. There was a ticket to pull it in into the southern room - keep it as you did it

- Keep the full-size stable 11534 on its piers above 11593. Leave Black Moon Street 11525 full size. Do not squeeze either room south.
- Verify the figure remains visible from the river and after returning from the stable (FIX.1247). Preserve the unrelated farmhouse in MAPEDIT.1455.

The House Kit preview already has this footprint. Integrate the placement correction e535aad8a0 together with its supports. The earlier landed layout alone still has the superseded move. The combined hand spec has zero drift and tests.test_specs_apply passes. Verify the integrated view before closure.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1472.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-21: failed

The landing 369596246582 names it in a `Fixes:` trailer, but its rooms (11593) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1472): an unchanged room cannot pass, so it is open again.

## Outcome pending visual review, 2026-12-21

The landing reported an unchanged print for 11593. The user accepted the Tharbad stable in place. Keep that placement. Check the swimming and cutaway problem separately, from below the floor as well as above it.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. squeeze half withdrawn by the user; remaining swimmer/storey bug Owed: a picture after the next bake (FIX.1247 (needs-verification); check from below the floor too).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

## 2026-12-29 user decision

The user: “Move the stable onto the bank and keep the river clear”. This supersedes the former direction to keep the stable on piers.
