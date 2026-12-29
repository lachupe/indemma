---
id: "MAPEDIT.1652"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1f08750661ea1bd52258484523ee3f8c"
requested_at: "2026-12-29T15:35:43Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The transcript keeps the size you drag it to and no longer covers the room description panel"}
topic_plan: "self"
fast_check: "hud_resize_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "6f491373d474 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["hud_resize_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "6f491373d474 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1652 — resizing transcript window alwazs resets it back to log view

## Request and captured context

```json
{
  "context": {
    "current_room": "123251",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123251"
  },
  "created_at": "2026-12-29T15:35:43Z",
  "description": "resizing transcript window alwazs resets it back to log view",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 119718,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        -496,
        26.25,
        1256.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1f08750661ea1bd52258484523ee3f8c",
  "rooms": [
    {
      "authored": {
        "centre": [
          -5,
          -112
        ],
        "frame": "space:valinor-4",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:valinor-4",
        "position": [
          -5,
          -112,
          0
        ]
      },
      "key": "mume:10578781",
      "map_id": "123251",
      "mmapper_cell": [
        -5,
        -112,
        0
      ],
      "name": "Halls of Mandos"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:35:49.867Z"
  }
}
```

## What the picture shows

**View**
The camera sits above the south-centre of the room and looks north (heading 0, north up on the map). It looks down at about 46°, at height 26.25, with a 40° field of view. The viewed and current room is Halls of Mandos (map id 123251), which fills the frame.

**What is drawn**
- **Ground:** a square floor of dark grey-brown flagstones with a mottled pattern, bordered by a thin darker edge.
- **Walls:** pale cream/sandstone walls on all four sides, with dark slate-blue caps along their tops and tall corner pillars. The north (far) wall is the tallest in view. No doors or openings are visible in any wall.
- **Props, far/north-centre:** a dark wooden chest or throne with an orange selection ring, near the north wall.
- **Items, south-centre:** a hunting knife, a torch and a pair of slate pants, with labels under them, lying on the floor near the player.
- **Figure:** the player, Agronom, stands near the centre-south with a cyan ring under the feet.
- **Overlay:** a bug-report input box sits over the lower middle of the screen. It reads "ranscript window alwazs resets it back to log view". The transcript panel at lower left shows mapedit ticket messages.
- **Labels:** the room name, its description and "No mapped exits" appear at upper left.

**What looks wrong against the request**
- The request is about the transcript window resetting to log view. Nothing in the 3D room shows that problem. The transcript panel is a 2D UI panel, not part of the map.
- The room itself has no visible exits, and the text says "No mapped exits". That may be correct for this room, but it is the only thing in the map area that could be broken.

**Also seen:** the minimap at top right shows separate clusters of cells with gaps between them. They do not appear to be related to the request.

**Likely target**
- **Room 123251, Halls of Mandos:** the viewed room, which the request most likely does not concern. Confidence is high that this is the viewed room, and low that it is the subject of the request.
- The request most likely concerns the transcript window UI, not any captured room or map piece. Confidence is moderate.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The transcript keeps the size you drag it to and no longer covers the room description panel.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1652.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`hud_resize_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: hud_resize_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: hud_resize_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
