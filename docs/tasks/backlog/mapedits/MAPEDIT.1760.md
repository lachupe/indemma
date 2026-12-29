---
id: "MAPEDIT.1760"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9a9d0ff4655f6fd8bb1b533b9dde50c2"
requested_at: "2026-12-29T16:08:40Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Looking at your score no longer plays the hurt sound"}
topic_plan: "self"
fast_check: "fight_sounds_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "73dcd9b52cfe 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["fight_sounds_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "73dcd9b52cfe 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1760 — char makes "hurt" sounds when i score from time to time

## Request and captured context

```json
{
  "context": {
    "current_room": "1975",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1975"
  },
  "created_at": "2026-12-29T16:08:40Z",
  "description": "char makes \"hurt\" sounds when i score from time to time",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 103646,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1340.29,
        17.39,
        827.34
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "9a9d0ff4655f6fd8bb1b533b9dde50c2",
  "rooms": [
    {
      "authored": {
        "centre": [
          110,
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
          110,
          -86,
          1.24448025226593
        ]
      },
      "key": "mume:13608374",
      "map_id": "1975",
      "mmapper_cell": [
        110,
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
    "received_at": "2026-12-29T16:08:47.211Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks straight north (heading 0) from high above, tilted down about 46 degrees, with a 40-degree field of view. The player, Agronom, stands near the centre-bottom of the frame in room A Dark Grove (map id 1975), which is also the current and viewed room.

**2. What is drawn:**
- **Ground:** dark, muddy green-grey terrain fills most of the frame, with scattered darker patches and faint yellow-brown specks.
- **Trees:** large dark trunks and canopies stand at the top of the frame, mostly north of the player, with one thick trunk top-centre and another near the top-right.
- **Rocks:** dark, jagged rock or cliff shapes appear at the lower left and lower right, south of the player.
- **Figure:** Agronom is at the centre-bottom, a brownish armoured figure standing on a cyan ring on the ground.
- **Walls, doors, stairs, water, buildings, labels:** none visible in the 3D view.
- **Minimap (top right, outside the 3D view):** shows the surrounding area with a "Black Altar" label, not part of the room itself.

**3. What looks wrong against the request:** The request concerns a sound ("hurt" sounds when scoring), not the map. Nothing in the room geometry clearly contradicts it. The chat transcript shows the player repeatedly typing `score` while the prompt reads `HP:Hurt` or `HP:Fine`, which fits the request's wording, but no map change is indicated.

**Also seen:** The cyan ring under the player is probably a position or selection marker, though this is a guess. No gaps, floating pieces or overlapping walls are visible.

**4. Likely target:** Room A Dark Grove (map id 1975). Confidence that the request concerns this room: low. The request appears to be about a sound trigger, which the map cannot change. Confidence that no map edit is needed: moderate.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Looking at your score no longer plays the hurt sound.
- In a fight your hit points show MUME's word instead of an outdated figure once a hit has landed that MUME gave no new count for.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1760.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`fight_sounds_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: fight_sounds_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: fight_sounds_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
