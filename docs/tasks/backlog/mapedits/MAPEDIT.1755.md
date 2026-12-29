---
id: "MAPEDIT.1755"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0ee21cc0274997b0ff981f76d60942fd"
requested_at: "2026-12-29T16:02:06Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Pointing at an effect under your portrait now shows what it is"}
topic_plan: "self"
fast_check: "effects_strip_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "3711c12dedc5 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["effects_strip_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "3711c12dedc5 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1755 — no tooltip on effects at avatar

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
  "created_at": "2026-12-29T16:02:06Z",
  "description": "no tooltip on effects at avatar",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 154480,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1327.43,
        15.99,
        826.03
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0ee21cc0274997b0ff981f76d60942fd",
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
    "received_at": "2026-12-29T16:07:32.836Z"
  }
}
```

## What the picture shows

**View**
The camera stands high above and slightly south of the grove, looking north (heading 0) and tilted down about 46°. The player's avatar, Agronom, is in room 1969, A Dark Grove, which is the viewed room. The avatar sits near the bottom centre of the view, in the cyan ring.

**What is drawn**
- **Ground:** dark, mossy grey-green ground across the whole view, with no walls, doors, stairs, water or cliffs visible.
- **Vines:** a dense tangle of brown-green vines in the middle, labelled "Thick tangle of vines" and "Mass of vines", with a further vine mass to the right.
- **Creatures (north of the avatar):** two grizzled werewolves, one dark and standing up at left-centre and one lower in the centre, plus a brown boar at right-centre.
- **Target rings:** red rings on the monsters and a cyan ring under the avatar.
- **Labels:** name tags above the monsters, with "Wounded" bars.
- **Overlay:** a bug-report text box in the lower centre reads "no tooltip on effects at avatar". A hover label "Tree" appears at top left.
- **Top left (UI):** the avatar portrait, HP 393/394, and a row of three small effect icons beside "fighting", at about x 205, 235 and 263, y 110. The middle icon has a highlight ring.
- **Top right (UI):** a minimap and a clock showing 01:00 Night.

**What looks wrong against the request**
The request says the effect icons at the avatar have no tooltip. In the picture, the effect icons beside the avatar portrait (around x 205–263, y 110) show no tooltip when hovered, while the world object "Tree" does show one. The tooltip for those effects should appear. The request does not ask for any change to the 3D scene.

Also seen: the top-of-screen "no ride" text and the "Black Altar" minimap label are unrelated to the request.

**Likely target**
- Room 1969, "A Dark Grove" (map key mume:7764760), is the room the player is in. Confidence: high.
- The effect icons next to the avatar portrait in the UI are the likely target, not any 3D piece. Confidence: fairly high, since the bug text names them directly.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Pointing at an effect under your portrait now shows what it is.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1755.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`effects_strip_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: effects_strip_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: effects_strip_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
