---
id: "MAPEDIT.1359"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "926bb249254353c658f11fca12376efc"
requested_at: "2026-12-05T01:17:52Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "991cde2c-fe01-4750-a860-a25dcb327362", "Mapedits", "aa82079d-2d62-4806-aa7d-f30a19e14972", "mapedit-1359"]
stage: "in-progress"
branch: "mapedit/after-housekit-1224"
worktree: "mume3d-take-ticket"
stage_note: "Joined 2026-12-24 with the other three into mapedit/after-housekit-1224; redone on main after House kit lands; session archived, report in storage/mapedit-batch/1223/reports"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-take-ticket", "branch": "mapedit/after-housekit-1224", "started": "2026-12-24T09:50:43Z"}
---

# MAPEDIT.1359 — exit down is quite broken

## Request and captured context

```json
{
  "context": {
    "current_room": "5926",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5926"
  },
  "created_at": "2026-12-05T01:17:52Z",
  "description": "exit down is quite broken",
  "kind": "change",
  "map": {
    "name": "map.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "map.xml"
  },
  "picture": {
    "bytes": 233954,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 334.2,
      "looking_down_degrees": 33,
      "position": [
        5046.3,
        17.15,
        676.52
      ]
    },
    "format": "webp",
    "height": 939,
    "width": 1669
  },
  "request_id": "926bb249254353c658f11fca12376efc",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -76.75
        ],
        "frame": "",
        "size": [
          1,
          1.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          341,
          -77,
          1.24150812625885
        ]
      },
      "key": "mume:12721337",
      "map_id": "5926",
      "mmapper_cell": [
        341,
        -77,
        0
      ],
      "name": "Secluded Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.0.1",
    "world_key": "",
    "received_at": "2026-12-05T01:17:59.502Z"
  }
}
```

## What the picture shows

**View:** The camera looks north-northwest (heading 334°) from high above the ground, tilted about 33° down. The player figure stands near the bottom centre of the view with a cyan ring under their feet, so the player is most likely in Secluded Valley (map 5926), which is also the viewed and current room.

**What is drawn:**
- **Ground:** Green-yellow grass with scattered grass tufts across the whole view. Grey-beige rock slopes lie to the upper right and along the right edge.
- **Pit (far, upper centre):** A large, nearly black hole sits north of the player, with irregular edges. Inside it stand tilted grey-brown planks or beams, one leaning diagonally, and a red-capped post or stake at its upper-left rim.
- **Rocks:** Several brown boulders sit at the pit's southwest edge, with a cluster of dry brown leaves in front of them. A tall rock stands at the pit's near edge, with a smaller rock beside it. A further rock stands at the left edge of the view.
- **Path and trees:** A pale dirt track curves across the upper left. A large tree stands at the top left.
- **Lower corners:** Grey low-poly boulders sit at the bottom left, and a brown rock at the bottom right, beside a dark shadow patch.

**What looks wrong against the request ("exit down is quite broken"):**
- The down exit's pit is a black void with no proper rim or floor. Its edges and the dark area look like missing ground rather than a passage going down. It should read as a clear opening with walls or a drop.
- The planks inside the pit look tilted and floating, not fixed to a floor or frame.
- The red post at the upper-left rim looks like a stray prop that does not match the exit.

**Also seen:**
- Grey slabs and a dark shadow patch at the bottom right look like stray geometry.
- The rocks around the pit overlap the pit edge.

**Likely target:** The pit north of the player, in Secluded Valley (5926). I am fairly confident (about 75%) it is the down exit's drawn opening, because the request names the down exit and this is the only exit-like feature in the view. The exact connected room below is not visible in the picture.

_Read at intake on 2026-12-05 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1359.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1387 (A sentence about a level side decides what a way up or down looks like), and this ticket waits for it.

## Session 2026-12-23

No code change. Inferred (the request picture was not on this machine): the black pit with planks was WayBuilder.throat()'s painting, deleted by 91a2d3c278 (FIX.879). Proven in the 2026-12-23 bake data: 5926 down is still a climb, from the sentence about the western side; door tangle, hidden. Read in code: unfound nothing shows; found, a real well with a growth lid. The kind waits with FIX.1387 (Fable 2026-12-22: no rule yet, no hand line for 5926). Missing: a current picture of 5926 for the user. Views: pit5926:5926:orbit:334:0.58:30, pit5926eyes:5926:eyes:334. Branch claude/mapedit-1359-00a29a @ 240a21927b, no commit.

## Status 2026-12-23

Looked into today; it waits on FIX.1387 (a sentence about a level side).
