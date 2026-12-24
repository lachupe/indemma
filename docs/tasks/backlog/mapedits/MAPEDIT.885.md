---
id: "MAPEDIT.885"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "613ba241c7fd0d39b9121c8e4ef62d25"
requested_at: "2026-11-16T21:14:23Z"
implementers: ["3fe97955-353c-4e8d-8408-4a840910224d", "mapedit-885"]
user_word: {"quote": "I think this is likely fixed. Caves were worked and reworked a lot and I have seen no openings anymore. Close", "day": "2026-12-24", "source": "chat in the MAPEDIT.885 session", "recorded_by": "3fe97955-353c-4e8d-8408-4a840910224d"}
closed: "2026-12-24"
---

# MAPEDIT.885 — when looking west from this room, the lids open up in two place, all west and in the north western c

## Request and captured context

```json
{
  "context": {
    "current_room": "2782",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2782"
  },
  "created_at": "2026-11-16T21:14:23Z",
  "description": "when looking west from this room, the lids open up in two place, all west and in the north western corner",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "613ba241c7fd0d39b9121c8e4ef62d25",
  "rooms": [
    {
      "authored": {
        "centre": [
          187,
          -69
        ],
        "frame": "space:a-tunnel-in-the-hills",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:a-tunnel-in-the-hills",
        "position": [
          187,
          -69,
          1
        ]
      },
      "key": "mume:391162",
      "map_id": "2782",
      "mmapper_cell": [
        195,
        -68,
        0
      ],
      "name": "A Tunnel in the Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:14:28.429Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage 2026-11-30

Verdict d (still open, never worked): Never fixed; stage note: not a view fade, the instance surround lays open ground W and NW of the tunnel, needs a surround/sky design call. Owner: caves-adjacent: instance surround (A Tunnel in the Hills). Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: keep open as is; no direction beyond the request itself yet.

## Map-edit package 2026-12-21

A fresh picture comes first; no fix is filed yet. 2782, 2026-11-16: "when looking west from this room, the lids open up in two place, all west and in the north western corner". Suspected: neither the surround nor the shell draws a lid over the empty cell (186,-68). Look from 2782 to the west and north-west; if still open, find which of the two should draw there.

## Session 2026-12-23

No change. The cave shell is closed seen from inside 2782 looking west (sight lines on today's bake; lid census flags only the mouths' open ends). North-west, cell (186,-68) is left to the surround on purpose as the ground outside 2725's west way out (to 17719 Hidden Trail), with no rock and no surround round it: guessed to be what was seen. FIX.1366 does not cover this room. Needs pictures, then a surround design call. branch claude/mapedit-885-25cba8 @ 240a21927b (no commit). views: m885w:2782:side:west, m885nw:2782:eyes:315, m885top:2782:orbit:0:0.8:12, m885mouth:2725:side:west

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-24

> I think this is likely fixed. Caves were worked and reworked a lot and I have seen no openings anymore. Close

Source: chat in the MAPEDIT.885 session. Recorded by 3fe97955-353c-4e8d-8408-4a840910224d.
