---
id: "MAPEDIT.1575"
kind: "mapedit"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1f2f2c6fcdaaf024f154f3bd1de5b145"
requested_at: "2026-12-27T12:06:35Z"
verification: {"visual": "Room 69 has an open way down inside the rim, no green ground"}
topic_plan: "self"
fast_check: "rule test"
deep_check: "space dump"
implementers: ["01a2b849-5b39-7700-85b4-8a0a16b65ae4", "Room 69 opening down", "UX toolbox", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "96d05de74006 2026-12-29"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# MAPEDIT.1575 — What is this green carped? there should be exit d, opening

## Request and captured context

```json
{
  "context": {
    "current_room": "69",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "69"
  },
  "created_at": "2026-12-27T12:06:35Z",
  "description": "What is this green carped? there should be exit d, opening",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 165716,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 15.6,
      "looking_down_degrees": 33,
      "position": [
        27.8,
        -8.06,
        15.26
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1f2f2c6fcdaaf024f154f3bd1de5b145",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -2
        ]
      },
      "key": "mume:5880434",
      "map_id": "69",
      "mmapper_cell": [
        25,
        -36,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T12:06:41.811Z"
  }
}
```

## What the picture shows

**View:** The camera stands above and slightly south of room 69 (Kizdin Crafts), looking north with a heading of about 16° east of north. It looks down at about 33°, so the room lies in front of the view, roughly centred. The room's map position is [28, -37, -2] and the camera is at [27.8, -8.06, 15.26], so the room sits ahead, not beside or below.

**What is drawn:**
- **Floor (centre, north of camera):** a large flat square of olive-green, mossy, carpet-like ground, filling almost the whole room.
- **Rim:** a raised, rough tan stone border runs along the near, left and right edges of the green square, with a sloped, eroded edge.
- **Back (far, north):** a tall tan rock wall or cliff face with dark crevices, rising above the floor.
- **Upper frame:** further stone slopes and ledges at the top of the picture.
- **Figures and labels:** none in the 3D view. The text panels, minimap and HUD are overlays, not scene content.
- **Props:** none visible. The room text mentions a massive statue splitting the path, but no statue appears in the picture.

**What looks wrong against the request:**
- The floor of room 69 is the green carpet-like patch. The request calls it a "green carped", which matches. It should probably be the cavern's stone path instead (guess: the room text describes a path and a corridor, not grass or moss).
- The request says there should be exit d (down) as an opening. The room lists "Exits: west, down", but the green floor is solid, with no hole, opening, stairs or drop anywhere in it. The down exit has no visible opening.

**Also seen:** the stone rim looks like a raised, separate border rather than a wall flush with the floor. The statue named in the room text is missing.

**Likely target:** room 69 (Kizdin Crafts, map id 69), its floor and the missing down opening. Confidence is moderate: the viewed room is clearly 69, but the floor texture and the missing opening are inferred from the picture and request, not confirmed.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

Session log, 2026-12-27 (Live session bugs): In the log: sent at 13:06:35 in room 69, entered from room 1 by up at 13:06:17 (line 1296). Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` (both machines).

## Acceptance

- Room 69 has a real opening for its exit down, seen from above, with nothing filling it.
- The green ground inside the stone rim is gone, and its cause is named (a rule that fills openings, or this room alone).
- The whole room is checked: exits west and down, the statue, the floor.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1575.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · e430c924ad4d · Codex kizdin

- reviewer: Codex kizdin
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: e430c924ad4d
- verdict: land
- check: land_holes_smoke
- source: storage/mapedits-1227/review-1575-second.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Independent review 2026-12-27 · 96d05de74006 · Codex kizdin

- reviewer: Codex kizdin
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 96d05de74006
- verdict: land
- check: land_holes_smoke
- source: storage/mapedits-1227/review-1575-second.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Verification 2026-12-29: failed

The landing 00cbffb4b0b4 names it in a `Fixes:` trailer, but its rooms (69) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1575): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

2026-12-29, Bugfixing: the automatic check reopened it because the baked room prints the same. The cure is in the client (land_holes.gd, instance_surround.gd, room_floor.gd: the land is cut at every drawn room's way down), so the baked room cannot change; e430c924ad and 96d05de740 are in main. Not looked at in a picture by this session.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
