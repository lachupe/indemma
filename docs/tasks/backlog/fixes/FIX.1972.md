---
id: "FIX.1972"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1555"]
owner: "unassigned"
request_id: "66f29501bb35287f47f46bab54163654"
requested_at: "2026-12-26T22:08:51Z"
verification: {"test": "smoke test"}
topic_plan: "self"
fast_check: "rented smoke tests"
deep_check: "review and landing gate"
implementers: ["64208652-83f0-4452-8229-dd427c229837", "Person menu: nod, follow, friend marks, Thurn", "people-menu"]
landed: "b300e671edfb 2026-12-27"
review: {"reviewer": "Opus subagent reviewer", "model": "opus", "day": "2026-12-27", "sha": "b664df9a71", "verdict": "land", "check": ["creatures_smoke"], "source": "independent review 2026-12-27 of b664df9a71, report returned to the building session", "topic": {}, "recorded_by": "64208652-83f0-4452-8229-dd427c229837", "landed": "b300e671edfb 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1972 — Thurn is actually a dwarf, not a man

## Request and captured context

```json
{
  "context": {
    "current_room": "24",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "24"
  },
  "created_at": "2026-12-26T22:08:51Z",
  "description": "Thurn is actually a dwarf, not a man",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 163408,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        131,
        0.48,
        101.19
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "66f29501bb35287f47f46bab54163654",
  "rooms": [
    {
      "authored": {
        "centre": [
          34,
          -40.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          34,
          -41,
          -3
        ]
      },
      "key": "mume:15923562",
      "map_id": "24",
      "mmapper_cell": [
        32,
        -37,
        0
      ],
      "name": "Felak Uzbad Khuzdul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T22:09:01.354Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0, north up on the map) from the south-east side of the room, tilted down about 46°, with a 40° field of view. The viewed room is Felak Uzbad Khuzdul (map id 24), the Dwarven king's throne hall. The player, Bimbarin, stands in the lower-middle of the view, marked by a teal ring.

**2. What is drawn:**
- **Ground:** Large pale grey-brown floor tiles with thin light seam lines, running across the whole picture.
- **Walls and edges:** Dark stone pillars or walls along the top edge. A white dashed line runs down the right side, probably a wall or edge marker.
- **Carpet:** A dark, ornate rectangular rug or platform sits left of centre, near the middle of the view.
- **Figures:** Thurn is centre-top, labelled "Thurn" above his head and standing on a faint ring. His figure looks upright and slender, with a tan tunic. Nearby are several short, bearded dwarven cityguards and a sergeant, plus "Thurin" at the left. A figure at the lower centre holds an axe and is probably the player.
- **Labels:** Name labels float over figures, and some overlap ("Dwarven cityguard" labels sit on top of one another).
- **Missing from the view:** No throne, no armour along the walls, and no wall-mounted regal carpets are visible.

**3. What looks wrong:**
- **Thurn's model:** Against "Thurn is actually a dwarf, not a man", the figure at centre-top (around x 918, y 420) reads as a taller, human-proportioned figure. The dwarven guards beside him look shorter and stockier. This is a guess from a small image; the face and beard are hard to make out.
- **Also seen:** The throne of black rock and the wall armour described in the room text are not drawn. Only part of the regal carpet appears. Labels overlap.

**4. Likely target:** Thurn's figure in room 24 (Felak Uzbad Khuzdul, map id 24). Confidence is moderate to high that the request concerns this figure, since the viewed room is 24 and Thurn is the only figure the request names. Confidence that his model is wrong in height or build is moderate, not certain.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Thurn and Vig are drawn as dwarves.
- A creature whose database race is a player race and whose name says no race is drawn as that race, not as a townsman.

## Validation

- tests/creatures_smoke.gd: Thurn and Vig are dwarves in the database; a name with no race word takes the database race.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1555.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · b664df9a71 · Opus subagent reviewer

- reviewer: Opus subagent reviewer
- model: opus
- day: 2026-12-27
- sha: b664df9a71
- verdict: land
- check: creatures_smoke
- source: independent review 2026-12-27 of b664df9a71, report returned to the building session
- recorded_by: 64208652-83f0-4452-8229-dd427c229837

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
