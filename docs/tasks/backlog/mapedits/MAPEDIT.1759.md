---
id: "MAPEDIT.1759"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ba619b574436b62c4a7e5b43fe0ae17e"
requested_at: "2026-12-29T16:03:55Z"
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

# MAPEDIT.1759 — transcript does not remember manual resize

## Request and captured context

```json
{
  "context": {
    "current_room": "1969",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1969"
  },
  "created_at": "2026-12-29T16:03:55Z",
  "description": "transcript does not remember manual resize",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 163000,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1327.25,
        16.25,
        825.78
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ba619b574436b62c4a7e5b43fe0ae17e",
  "rooms": [
    {
      "authored": {
        "centre": [
          109,
          -86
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
          109,
          -86,
          1.24915087223053
        ]
      },
      "key": "mume:7764760",
      "map_id": "1969",
      "mmapper_cell": [
        109,
        -86,
        0
      ],
      "name": "A Dark Grove"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T16:07:33.155Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about x 1327, z 826, height 16, looking north (heading 0) and tilted down about 46°, with a 40° field of view. The viewed and current room is A Dark Grove (map id 1969). The picture is mostly the game's 3D view of that grove, with the interface laid over it.

**What is drawn:**
- **Centre and upper area:** dark, mottled ground with grey-green stony patches and a few dead shrubs, fading to darkness at the top.
- **Mid-screen:** a grizzled werewolf (dark, shaggy figure) and two boars, each with a red selection ring. A large "Tree" tooltip box sits in the centre.
- **Right and lower centre:** several thick tangles of vines and "Mass of vines" entities, drawn as brown-green tendrils with red rings and red attack lines. Blue marks show hits.
- **Lower centre:** the player's figure, with a cyan ring under it.
- **Interface:** a bug report box at centre-lower with the text "transcript does not remember manual resize" typed in. A transcript panel fills the lower-left, roughly x 10–550 and y 560–1110, with combat and chat lines. A thin bar sits at its left edge. A minimap is at top right, and the status bar, skill buttons and combat panel are along the bottom.

**What looks wrong against the request:**
- The request concerns the transcript panel's size not being remembered. The picture shows the transcript at its current size, with no sign of a resize handle being dragged or a saved-size state. Nothing in the 3D scene relates to the request.
- The transcript panel's bottom edge sits very close to the command line, and its width is large relative to the map. This may be the sizing that was lost.

**Also seen:** the "Tree" tooltip floats over the scene with no clear source; "no ride" text sits at the top; the minimap labels are small and partly cut off.

**Captured rooms:** A Dark Grove (map id 1969) is the only captured room and is the viewed room. The request does not point at any map piece, so this is a weak match. The most likely target is the transcript window, which is not a map element. Confidence that the request is about the room: low.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The transcript keeps the size you drag it to and no longer covers the room description panel.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1759.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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

## Note 2026-12-29

Follow-up fix/log-size-key-1229@8014963ee7: the Log's automatic size was saved under log_auto, the key of the Log's automatic commands; now log_autosize. settings_sections, log_settings, hud_resize, auto_transcript, quiet_looks passed on the rented machine. Asked of Orga for tonight's landing.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
