---
id: "MAPEDIT.1822"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ae2aa47cafa9e0d9d031c695f9268bd4"
requested_at: "2026-12-30T21:51:05Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "7a2dbbc04934 2026-12-31"
landed_work: "f87690a67edf"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "ae609be3bc94e8ec1", "model": "opus", "day": "2027-01-01", "sha": "89fa1e415312", "verdict": "land", "check": ["test_side_compose.py"], "remaining": "scripts_compile, instance_surround and shader_compile at the landing commit; bake; pictures of 21967 and 112684 north", "source": "<storage>/topics/town-reports-1231/REVIEW-banks.md", "landed": "7a2dbbc04934 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
stage: "shots"
stage_note: "Missing to close: the rest of the work: scripts_compile, instance_surround and shader_compile at the landing commit; bake; pictures of 21967 and 112684 north; a review of what landed (it judged 89fa1e415312, the work is f87690a67edf); the picture check (the request stores a camera)"
---

# MAPEDIT.1822 — this is THE mirror of galadriel. Could be more serious!

## Request and captured context

```json
{
  "context": {
    "current_room": "21967",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21967"
  },
  "created_at": "2026-12-30T21:51:05Z",
  "description": "this is THE mirror of galadriel. Could be more serious!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 148988,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 89.3,
      "looking_down_degrees": 22.8,
      "position": [
        6397,
        1.55,
        1760
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ae2aa47cafa9e0d9d031c695f9268bd4",
  "rooms": [
    {
      "authored": {
        "centre": [
          426,
          -145
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          426,
          -145,
          0
        ]
      },
      "key": "mume:13325595",
      "map_id": "21967",
      "mmapper_cell": [
        426,
        -145,
        0
      ],
      "name": "At the Mirror of Galadriel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:51:10.947Z"
  }
}
```

## What the picture shows

**View:** The camera stands east of the room at about (6397, 1.55, 1760) and looks west-to-east, heading 89° (east), tilted down about 23°, with a 72° field of view. It is roughly head height and centred on the viewed room, 21967 "At the Mirror of Galadriel", which is the current room. The room's only exit is west.

**What is drawn:**
- **Centre:** A large white stone fountain on a faceted pedestal base. Its flat, round basin holds a pale blue water surface, and branch-like supports join the basin to the base. A label reads "Fountain".
- **Ground:** Olive-green grass with scattered dry grass tufts, lighter in the left foreground.
- **Far side and background:** Dense green bushes and ferns, with huge grey tree trunks rising on both sides. Yellow-green foliage sits at top left.
- **Sky:** Pale blue at the top.
- **Minimap (top right):** Shows the surrounding Lórien map with blue water tiles near the current room. It is not part of the 3D room.
- **Chat box (lower left):** Several "#createticket: mapedit request" entries. These are not part of the scene.

**What looks wrong against the request:**
- The request says this is THE Mirror of Galadriel and that the room should feel more serious. The room's centrepiece is a generic garden fountain labelled "Fountain", not a mirror or a reflective pool with a sacred look. Instead of the fountain, the request likely wants a mirror-style basin, probably with still, reflective silver water. This is a guess from the wording.
- The setting is a casual meadow: bushes crowd the room and the ground is plain grass. A more serious look would likely mean cleaner, more formal ground and fewer props around the basin. This is also a guess.

**Also seen:** Nothing clearly broken (no gaps, floating pieces or overlapping walls). The lighter pale strip in the bottom-left foreground may be a ground-edge artefact.

**Likely target:** Room 21967 "At the Mirror of Galadriel", specifically its fountain prop. I am fairly confident (about 85%) about the room, since it is the only captured room and the current and viewed room. I am less sure what exactly the request wants changed.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Mirror of Galadriel 21967 is a carved basin that reads as the place's centre.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1822.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_lorien_rooms.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2026-12-31 · f87690a67edf · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: f87690a67edf
- verdict: land
- check: model_water_smoke, test_lorien_rooms.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2026-12-31

21967 on 731735053e: basin on a round white plinth with a path from the bridge. Right as a shape; the reflection from above on web and mobile and the smeared lumps on the lawn are left. (storage/topics/town-reports-1231/pics-main/mirror.png, mirror-eyes.png)

## Independent review 2026-12-31 · 8bb37d388a04 · ae609be3bc94e8ec1

- reviewer: ae609be3bc94e8ec1
- model: opus
- day: 2026-12-31
- sha: 8bb37d388a04
- verdict: land
- check: test_side_compose.py
- remaining: bake, then pictures of 21967 and 112684 north
- source: <storage>/topics/town-reports-1231/REVIEW-banks.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2027-01-01 · 89fa1e415312 · ae609be3bc94e8ec1

- reviewer: ae609be3bc94e8ec1
- model: opus
- day: 2027-01-01
- sha: 89fa1e415312
- verdict: land
- check: test_side_compose.py
- remaining: scripts_compile, instance_surround and shader_compile at the landing commit; bake; pictures of 21967 and 112684 north
- source: <storage>/topics/town-reports-1231/REVIEW-banks.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
