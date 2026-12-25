---
id: "MAPEDIT.1522"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "655764b237d2dd98476f1cf04b74e2d4"
requested_at: "2026-12-22T19:35:38Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
landed: "73933b27c102 2026-12-23"
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_gate_tower.py", "gate_tower_smoke"], "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "73933b27c102 2026-12-23", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
implementers: ["feat/tharbad-gate-tower-1222 session"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1522 — This does not look like a city gate

## Request and captured context

```json
{
  "context": {
    "current_room": "11543",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11543"
  },
  "created_at": "2026-12-22T19:35:38Z",
  "description": "This does not look like a city gate",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 242376,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 357.7,
      "looking_down_degrees": 28.8,
      "position": [
        2992.74,
        10.82,
        2450.42
      ]
    },
    "format": "webp",
    "height": 1080,
    "width": 1920
  },
  "request_id": "655764b237d2dd98476f1cf04b74e2d4",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -187
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -187,
          0
        ]
      },
      "key": "mume:3443327",
      "map_id": "11543",
      "mmapper_cell": [
        213,
        -187,
        0
      ],
      "name": "Inside the North Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.3.0",
    "world_key": "",
    "received_at": "2026-12-22T19:35:46.464Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the room and looks north (heading about 358°, so north is up on the map), tilted down about 29° and raised. The viewed room is 11543, "Inside the North Gate of Tharbad", and the player stands in it, centre-foreground.

**What is drawn:**
- **Ground:** grey-brown cobblestone paving across the whole room.
- **Side walls:** tall grey stone walls with crenellations run along the left (west) and right (east) edges, receding toward the far end.
- **Far (north) side:** a lower stone wall with merlons, with a dark brown wooden door panel set in a gap in its centre. Taller wall sections with crenellations rise behind it.
- **Left-middle:** a brown wooden table or bench (the label reads "desk").
- **Behind the north wall:** barrels and a strip of dirt or grass beyond.
- **Figure:** the player stands centre-foreground inside a cyan selection ring.
- **Labels:** the info panel lists exits north and south, a north door, and "Missing: gate, city wall and ledge, guard post".

**What looks wrong against the request ("does not look like a city gate"):**
- The north side has a plain wooden door panel in a low wall gap, where a city gate should show a gatehouse, arch or portcullis. The gate is missing.
- The city wall and its walkway ledge are missing. The side walls read as a courtyard enclosure, not ramparts.
- No guard post is drawn. The desk at left may be the only furniture, and it stands in the open rather than in a post.

**Also seen:** the north wall's top edge and the merlons look slightly out of scale with the side walls. Barrels sit behind the wall without a clear base.

**Captured rooms:** only room 11543, "Inside the North Gate of Tharbad" (map id 11543), is in the context. I am highly confident it is the room the request refers to, since it is the viewed and current room and its label matches the missing-piece list.

_Read at intake on 2026-12-22 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Decision of the user, 2026-12-22

Asked "Tharbad's north gate: the big gate tower as the whole room?", with a sketch of the choices (the tower at full size, the
tower at two thirds, the south gate's gatehouse), the user answered: "Yes, big tower". So `Tharbad_Gate_Tower` stands as room
11543 at its own size, unscaled, centred on the gate line, see-through while the character stands in it, with a timber gate in
its passage. It was missing because the ring's rule named 11215, the room outside, and the gate's row is 11543.

## Acceptance

- Room 11543 reads as a city gate ("This does not look like a city gate"): Tharbad_Gate_Tower stands there as the whole room, at full size, unscaled, centred on the gate line ("Yes, big tower", the user, 2026-12-22).
- A timber gate hangs in its passage, and the passage stays open to walk.
- The tower is see-through while the character stands in it.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1522.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Related

MAPEDIT.485 (open) asks for the gateway model at this room (11543).

## Acceptance added 2026-12-24

The independent reviewer replaced the empty Acceptance line with bullets from the user's words of 2026-12-22.

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_gate_tower.py, gate_tower_smoke
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
