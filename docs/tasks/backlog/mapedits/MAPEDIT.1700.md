---
id: "MAPEDIT.1700"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f7163e710a71157f1b93fd37faa824e2"
requested_at: "2026-12-29T00:42:38Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2244"
---

# MAPEDIT.1700 — the housess all over the place still use OLD kits. I'd say make them ALL use new kit. We have the sa

## Request and captured context

```json
{
  "context": {
    "current_room": "105222",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105222"
  },
  "created_at": "2026-12-29T00:42:38Z",
  "description": "the housess all over the place still use OLD kits. I'd say make them ALL use new kit. We have the same problem as with all the buildings outside before. RETIRE ALL OLD KITS, i guess",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 229576,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 60.3,
      "looking_down_degrees": 14.3,
      "position": [
        5785.6,
        15.81,
        -194.71
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f7163e710a71157f1b93fd37faa824e2",
  "rooms": [
    {
      "authored": {
        "centre": [
          395,
          -4
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          391,
          -21,
          0
        ]
      },
      "key": "mume:16771260",
      "map_id": "105222",
      "mmapper_cell": [
        395,
        -4,
        0
      ],
      "name": "The Northern Last Homely Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:42:44.933Z"
  }
}
```

## What the picture shows

**View:** The camera stands east-northeast of the room (heading 60.3°, between north and east) at height about 15.8, looking down about 14° across the room. The viewed room is The Northern Last Homely Home (map id 105222, in space rivendell-2), and the player appears to stand in it.

**What is drawn:**
- **Ground:** Grey flagstone paving in the foreground. A wooden plank deck runs diagonally through the centre, with a small dark octagonal wooden platform on the right and a stone fountain or basin mid-right. Green lawn lies beyond the deck.
- **Walls:** Cream plastered walls with arched brown wooden doors line the deck on the left. Grey stone walls enclose a courtyard on the far left. A translucent pale stone wall with arched openings and pillars sits in the foreground.
- **Buildings:** Cream-walled houses with large green hipped roofs stand on both sides. A dark grey stone building with a green roof is at top centre, and another green-roofed block is on the right.
- **Props and figures:** A small dark standing figure is at centre-left on the deck. Trees fill the background and a tall stone pillar stands mid-right.
- **Labels:** The minimap at top right shows room labels, partly legible.

**What looks wrong against the request:** The request says the housings still use OLD kits and should all use the new kit. The picture does not show kit identifiers, so I cannot confirm which kit each building uses. Visually, the houses mix grey stone, dark grey and cream walls, which may be the old/new difference, but this is a guess. The foreground stone wall and the right-hand wall look semi-transparent, which may be a rendering problem.

**Also seen:** The chat log is full of "Not connected to MMapper" errors and mapedit ticket lines. The bug-report box is cut off, showing only "ings outside before. RETIRE ALL OLD KITS, i guess".

**Likely target:** The viewed room 105222 (The Northern Last Homely Home) is most likely the subject, since it is the only captured room and it is a housing room. Confidence is moderate, and I cannot tell from the picture which other housing rooms are affected.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1700.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2244

The same report of the user, already built there and handed over for the bake of 29 December
