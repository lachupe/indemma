---
id: "MAPEDIT.1754"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "48820a423b5229c22b9f3ed01bf33c35"
requested_at: "2026-12-29T16:00:35Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "A creature that dies is at once named as a corpse and loses its target rings"}
topic_plan: "self"
fast_check: "combat_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "ae2e1a42ade2 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["combat_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "ae2e1a42ade2 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1754 — dead mobs should not still have the name of original mob, but corpse of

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
  "created_at": "2026-12-29T16:00:35Z",
  "description": "dead mobs should not still have the name of original mob, but corpse of",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 141708,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1328,
        15.99,
        826.03
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "48820a423b5229c22b9f3ed01bf33c35",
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
    "received_at": "2026-12-29T16:00:41.759Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0, north up) and tilts down about 46 degrees from high above the ground. It frames room 1969, "A Dark Grove", which is the current and viewed room. The player, Agronom, stands at the bottom centre of the view, which is the south part of the room.

**2. What is drawn:**
- **Ground:** dark slate-grey and blue-grey, with darker patches and scattered dark tree silhouettes around the edges. No walls, doors, stairs, water or buildings are visible.
- **Mobs, north-west (upper left):** a grizzled werewolf with a red hostile ring and a label "Grizzled werewolf". A second "Grizzled werewolf" label sits lower-left, near the centre.
- **Mobs, centre and north-east:** a mass of vines with a red ring, a health bar and the label "Mass of vines" (status "Fine"). A second "Mass of vines" label stands over a vine mass to the right. A yellow-green "Thick tangle of vines" label floats above the central vine mass.
- **Player (south, bottom centre):** a cyan ring under Agronom, who is shown as "fighting". Agronom's HP is 393/394.
- **Labels drawn in the 3D view:** a "Tree" tooltip sits centre-right, over a prop.
- **UI overlays:** the bug report box contains the typed text "still have the name of original mob, but corpse of". The minimap at top right shows the wider map.

**3. What looks wrong against the request:**
- The request says dead mobs should be labelled "corpse of" plus the original name, not the bare original name. No label in the picture reads "corpse of". The "Mass of vines" and "Grizzled werewolf" labels appear on mobs that are still alive (red hostile rings, combat text, and a health bar on the vines).
- Also seen: the two "Mass of vines" labels and the "Thick tangle of vines" label float in mid-air with no clear body under them. This is a guess, since it may be the rendering of a dead mob's remains.

**4. Likely pieces the request points at:** Room 1969, "A Dark Grove" (map key mume:7764760), is the only captured room. The mob labels in this room are the likely target. I am fairly confident about the room. I am less sure whether the "Thick tangle of vines" label is the dead-mob case, since the picture does not show a corpse clearly.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A creature that dies is at once named as a corpse and loses its target rings.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1754.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`combat_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: combat_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: combat_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
