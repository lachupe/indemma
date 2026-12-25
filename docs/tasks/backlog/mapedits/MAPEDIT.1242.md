---
id: "MAPEDIT.1242"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "498a34e20b07ded98564e3dc00d6a103"
requested_at: "2026-11-26T21:42:37Z"
covered_by: "FIX.794"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1242 — exit north has no walls, only an arch

## Request and captured context

```json
{
  "context": {
    "current_room": "3857",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3857"
  },
  "created_at": "2026-11-26T21:42:37Z",
  "description": "exit north has no walls, only an arch",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "498a34e20b07ded98564e3dc00d6a103",
  "rooms": [
    {
      "authored": {
        "centre": [
          218,
          -11
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          218,
          -11,
          0
        ]
      },
      "key": "mume:7425888",
      "map_id": "3857",
      "mmapper_cell": [
        218,
        -11,
        0
      ],
      "name": "Animal's Court"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T21:42:42.646Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis (round 1, 2026-11-27; not fixed, WIP)

Cause: Gordun's barn 3859 (CITY, no ceiling words) is under the open sky (SkyRule), so MapBuildings.doorless_wall() sees two open rooms
(mine == theirs) and the side 3857 N / 3859 S is kind `none` from both faces; the timber arch (the words' "double doors", read as an arch)
then stands free (side_compose: an arch between two open CITY squares stands free). The barn's other three sides are the town's walls
(town_side). Fornost is a city: its sides are drawn by the city builder from MapPresentation.boundary(), not by side_pieces, so a side-pass
rule (tried: "a room closed on every other side has the arch in its wall") changes nothing at 3857 and was reverted.

Next action: decide the rule in boundary()/doorless_wall(): a CITY room that is a building by its trade (a SHOP family mobflag, a STABLE
loadflag) or by its reading (indoors, built) is a building whatever its sky, so its doorless way to the open is its wall's doorway. About 80
CITY shop rooms would be touched: needs a census and pictures first. The stables 3858 (3857 E) has the same open side.
Pictures: storage/tmp/round1/R1a/final/before-3857-eyes0.png, before-3857-play.png.

## Triage 2026-11-30

Verdict d (still open, never worked): Diagnosed only (90af4ae9b WIP): Gordun's barn 3859 is under open sky so doorless_wall sees no wall and the arch stands free; the rule in boundary()/doorless_wall is not built, ~80 CITY shop rooms need a census first. Owner: cities (Fornost). Table: docs/tasks/triage-stale-1130.md.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still broken. FABLE IT

## Root cause (2026-12-02)

Covered by FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Status 2026-12-23

Checked in the baked data of today: it looks met. today 3857 north: kit walls (wall, wall-half, corner) flank the 4 m arch; 3859 is roofed with four kit walls. Changed after the rejection Owed: a picture after the next bake (guard: none; confirm with MAPEDIT_1242:3857:side:north).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
