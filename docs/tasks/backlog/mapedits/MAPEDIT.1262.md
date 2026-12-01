---
id: "MAPEDIT.1262"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b5003979714f9f0b640778d2594dc927"
requested_at: "2026-11-28T00:27:58Z"
stage: "shots"
branch: "caves/b10b-shell-shaft@fec79f97e"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1262 — hier the character stand to the knee in the stone and exit down is also hiding its arrow in the ston

## Request and captured context

```json
{
  "context": {
    "current_room": "118904",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118904"
  },
  "created_at": "2026-11-28T00:27:58Z",
  "description": "hier the character stand to the knee in the stone and exit down is also hiding its arrow in the stone most of the time",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 81732,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 298.9,
      "looking_down_degrees": 20.3,
      "position": [
        5638.23,
        -4.68,
        1442.27
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "b5003979714f9f0b640778d2594dc927",
  "rooms": [
    {
      "authored": {
        "centre": [
          378,
          -125
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          378,
          -125,
          -2
        ]
      },
      "key": "mume:2249195",
      "map_id": "118904",
      "mmapper_cell": [
        378,
        -124,
        0
      ],
      "name": "Long Slope"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:28:04.321Z"
  }
}
```

## What the picture shows

**View**

The camera looks roughly west-northwest (heading 298.9°, i.e. between west and north on the map). It sits slightly above the ground and tilts down about 20°. The player's room is Long Slope (map id 118904), which is also the viewed room.

**What is drawn**

- **Ground:** Uneven brown-grey cave floor with cracks and rubble, lit warmly near the centre and fading to near-black at the edges.
- **Player figure:** A small figure in a brown hooded robe, standing in the middle of the frame on the flat floor, just left of the pit. A small yellow glowing marker sits at its lower body.
- **Pit (east/right of the figure, slightly far):** A sunken rectangular recess with a stone lip along its near-right edge. Its interior is very dark. This looks like the down exit.
- **Down arrow:** A small white downward arrow floats over the far rim of the pit, partly shaded.
- **Walls:** A large curved rock wall runs diagonally from the centre-right to the far right edge, high above the floor. A taller rock wall or ridge stands at the far left, and a tall stone pillar with rubble at its base rises in the upper left-centre.
- **Background:** Dark cave ceiling and walls, with no labels beyond the arrows.

**What looks wrong against the request**

- **Character "to the knee in the stone":** The figure's feet appear to rest on the flat floor. It does not look sunk into stone up to the knee (guess: the player may be describing a clipping or sinking effect that is not visible in this still).
- **Down arrow hidden in stone:** The down arrow over the pit rim looks partly embedded in the slope and shadow, which fits the request's complaint that it is hidden most of the time. It should sit clearly above the down exit.

Also seen: the pit edge is a hard-edged box with no clear stairs or ramp into it. Shadowing on the arrow makes it hard to read.

**Likely target**

Long Slope (118904), the viewed and current room. Confidence is moderate for the down-arrow issue, since the arrow is visibly half-hidden. Confidence is lower for the knee-deep stone issue, since the figure looks standing on the floor in this frame.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-29 laptop batch): Long Slope 118904 stands stacked over Lofty Cavern 118902 (a 2 x 2 cavern whose words give it a ceiling "so high it cannot be seen"); the knee-deep floor and the down arrow in the stone look like the grown cavern's rock reaching into the room above, which needs a code or rule fix and a bake to check, not a move. Left open.
Track: FEAT.272 (ways up and down, 2026-11-29)
