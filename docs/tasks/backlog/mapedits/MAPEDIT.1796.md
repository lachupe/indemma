---
id: "MAPEDIT.1796"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cc5e7bc02567b3872e816a5a73f75349"
requested_at: "2026-12-30T00:21:42Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Turn the view in third person: the minimap shows the way you look", "visual": "Seen in the game: the minimap shows the way you look"}
topic_plan: "self"
fast_check: "third_person_camera_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "78438a6692c1 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["first_person_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "78438a6692c1 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "78438a6692c1 2026-12-30", "scope": "c66877a5ac4d08ce2f988e7bff0defcb52831fbe8e3d911aed6d2d3bf1d7d44a", "cameras": ["2292|1948.9:7.68:913.54:289.4:11.7"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1796/b899774b520bb8758463337a72274ab5213f666e58bc8d744f062cbbc0c338cd-2026-12-31-2292-player.png", "<keep>/finds/after-pictures/MAPEDIT.1796/ae193d01a2c3c216a8f844ff88b80c8f64df7675444a2e47e2a08d0077f8209c-2026-12-31-2292-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1796/6f0e0ea886f11fb4d4e10c2d88dabfab6ceb7de40ca01e8eb538f581e0c43f3d-2026-12-31-third-person-a.png", "<keep>/finds/after-pictures/MAPEDIT.1796/3a3c100d7fc0d200dc0e7d4fcc03bd3284811ac996c9b8c7cbcad8b69dc2937c-2026-12-31-third-person-b-turned.png"], "condition": "Seen in the game: the minimap shows the way you look", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: an arrow at the player's dot on the minimap points the way of the view and turns with it"}
closed: "2026-12-31"
---

# MAPEDIT.1796 — third person minimap SHOULD also show where I am looking

## Request and captured context

```json
{
  "context": {
    "current_room": "2292",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2292"
  },
  "created_at": "2026-12-30T00:21:42Z",
  "description": "third person minimap SHOULD also show where I am looking",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 144736,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 289.4,
      "looking_down_degrees": 11.7,
      "position": [
        1948.9,
        7.68,
        913.54
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "cc5e7bc02567b3872e816a5a73f75349",
  "rooms": [
    {
      "authored": {
        "centre": [
          147,
          -92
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
          147,
          -92,
          0.900560438632965
        ]
      },
      "key": "mume:10626392",
      "map_id": "2292",
      "mmapper_cell": [
        147,
        -92,
        0
      ],
      "name": "Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:21:48.389Z"
  }
}
```

## What the picture shows

**View**
The camera stands behind and above the player, Agronom, and looks at heading 289.4°, which is west-northwest (about 19° north of west), tilted down 11.7°. Its height is about 7.7 units. The player stands in room Plains (map id 2292), which is both the current and the viewed room. It is night (20:55).

**What is drawn**
- **Ground:** open plain of tall, pale-green grass with darker patches. It fills the whole foreground.
- **Player:** Agronom, a figure in a dark cloak, stands near the centre with a cyan ring under the feet, which marks the selected character.
- **Labels:** "corpse of Slithering snake" sits left of centre on the grass. "Garden snake" with a yellow "D" marker sits right of the player, closer to the camera.
- **Far side (north/west, ahead of the view):** a low stone wall to the left, a ruined stone wall in the middle distance, a dark tree line, and rising hills. A flat-roofed building sits on the right horizon.
- **Sky:** dark blue night with a few stars.
- **Overlays:** a yellow bug-report box in the middle reads the request text. Exit letters N, E and W sit at top-left. The top-right minimap shows the room layout, a white dot for the player and a few red dots.
- **Chat log:** bottom-left, showing mapedit messages and bash attempts on a tangle.

**What looks wrong against the request**
- **Minimap, top-right:** the request asks that the minimap also show where the player is looking. The minimap shows only the white player dot with no view wedge, cone or arrow pointing toward heading 289°. This is the missing feature.
- **Minimap, top-left icon (about 1596,50):** a small red arrow sits on the compass-like icon. It may be a north needle, not a view direction, and it does not point from the player dot.

**Also seen**
- The red dots on the minimap (near 1670,185 and 1725,240) are unlabelled. They may be mobs, doors or exits.
- No broken geometry is visible in the 3D view.

**Likely target**
The request points at the minimap in the top-right corner, in the context of room 2292 (Plains). I am fairly sure of this, since the bug-report text is on screen and the minimap has no view indicator.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Turn the view in third person: the minimap shows the way you look.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1796.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: first_person_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: first_person_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1796/b899774b520bb8758463337a72274ab5213f666e58bc8d744f062cbbc0c338cd-2026-12-31-2292-player.png
- <keep>/finds/after-pictures/MAPEDIT.1796/ae193d01a2c3c216a8f844ff88b80c8f64df7675444a2e47e2a08d0077f8209c-2026-12-31-2292-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1796/6f0e0ea886f11fb4d4e10c2d88dabfab6ceb7de40ca01e8eb538f581e0c43f3d-2026-12-31-third-person-a.png
- <keep>/finds/after-pictures/MAPEDIT.1796/3a3c100d7fc0d200dc0e7d4fcc03bd3284811ac996c9b8c7cbcad8b69dc2937c-2026-12-31-third-person-b-turned.png
