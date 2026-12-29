---
id: "FIX.1989"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["707fe81b88335bff73a6ae8073b5e286"]
verification: {"scenario": "The north way of 1384 is seen and labelled, nothing over the deck"}
topic_plan: "self"
fast_check: "bake-side mouth tests"
deep_check: "views before and after"
landed: "57018b20d81e 2026-12-28"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.1989 — North exit missing beneath the large bridge at 1384

## Goal and scope

North exit missing beneath the large bridge at 1384.

## Covers

### Beneath a Large Bridge (1384)

> exit north is missing

707fe81b88335bff73a6ae8073b5e286 · <keep>/finds/request-pictures/707fe81b88335bff73a6ae8073b5e286.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "1384",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1384"
  },
  "created_at": "2026-12-27T00:09:48Z",
  "description": "exit north is missing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 140958,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 352,
      "looking_down_degrees": 55.9,
      "position": [
        593.65,
        16.41,
        668.48
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "707fe81b88335bff73a6ae8073b5e286",
  "rooms": [
    {
      "authored": {
        "centre": [
          63,
          -76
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
          63,
          -76,
          -0.368760883808136
        ]
      },
      "key": "mume:12130399",
      "map_id": "1384",
      "mmapper_cell": [
        62,
        -76,
        -1
      ],
      "name": "Beneath a Large Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:09:54.266Z"
  }
}
```

## Acceptance

- From 1384 the north way to 100528 shows as a dark opening with its label; nothing stands on or over the deck of bridge 257 (MAPEDIT.128).
- The 13 other known-open portals with look none are read one by one; hidden ones stay hidden (ADR 0504).

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.

## Cause 2026-12-27

North at 1384 is a known open exit to 100528. The hand row for space:within-a-rocky-passage says look none (MAPEDIT.128: no entrance model over the deck), and layout_placement.py:635 turns that into nothing drawn outside at all. Cure: tell 'no model' from 'nothing outside' and give the side its dark opening in the abutment (FIX.904). Needs a bake. 13 other known-open portals share the row value and are read one by one.

## Independent review 2026-12-27 · 37b2f799f8c5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 37b2f799f8c5
- verdict: land
- check: test_edges_portals.py
- remaining: after the bake: 1384:north in mouth_seats.json and a picture
- source: storage/topics/bugfixing-1224b/review-independent-48.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 601f7ec112 (fix/bugfixing-joint-1227s) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Second bake batch, in Bake maintenance's combined bake.

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: does NOT hold: 1384 north shows no opening and no label (storage/rented/results/probe-look-nb4-1228-1228-083508-3888879/pics/1384n.png). Back in work.

## Decisions and evidence

28 Dec, stopped by the bug fixing session: fix/1989-leg-before-mouth-1228 @ 2af3210497 (bridge leg before the mouth, test red and green) changes nothing one sees at 1384 (pictures south before and after identical), so it is not handed over. Hide probe at 1384 south: the dark mass is drawn by the world terrain node, the dripping dark pieces by the room's dressing; which mesh is not proven. Open: why no opening shows north. Next: a probe of 1384 that prints position, bounds and visibility of the entrance's own node.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
