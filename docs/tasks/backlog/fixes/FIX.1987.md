---
id: "FIX.1987"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["673792d82288292ecf49328dd7b865e8"]
verification: {"scenario": "The facade at 104477 looks the same near and far"}
topic_plan: "self"
fast_check: "far_levels_smoke"
deep_check: "pictures near and far"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "c408b8ab6822 2026-12-28"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "eba62df529aa", "verdict": "land", "check": ["far_levels_smoke"], "remaining": "picture after the landing", "source": "storage/topics/bugfixing-1224b/review-independent-50.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "c408b8ab6822 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1987 — Forlond wall textures break at distance on Lhun Street

## Goal and scope

Forlond wall textures break at distance on Lhun Street.

## Covers

### Lhun Street (104477)

> This elven wall textures are broken from this distance, but if you come closer, they get fixed

673792d82288292ecf49328dd7b865e8 · <keep>/finds/request-pictures/673792d82288292ecf49328dd7b865e8.webp

## Request and captured context

```json
{
  "context": {
    "current_room": "104477",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104477"
  },
  "created_at": "2026-12-27T00:03:50Z",
  "description": "This elven wall textures are broken from this distance, but if you come closer, they get fixed",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 133062,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 39.7,
      "looking_down_degrees": 14.3,
      "position": [
        -29.02,
        5.9,
        671.68
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "673792d82288292ecf49328dd7b865e8",
  "rooms": [
    {
      "authored": {
        "centre": [
          25,
          -76
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          25,
          -76,
          0
        ]
      },
      "key": "mume:16338703",
      "map_id": "104477",
      "mmapper_cell": [
        25,
        -76,
        0
      ],
      "name": "Lhun Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:03:57.420Z"
  }
}
```

## Acceptance

- Compare the same façade near and far at 104477.
- Preserve surface continuity across detail transitions.

## Validation

Replay the captured view and the return approach on the candidate build. Record the build and matched views.

## Handoff / resume

Filed from the 27 December reports. No runtime verification yet.

## Independent review 2026-12-27 · f6b0d6e8e9e0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: f6b0d6e8e9e0
- verdict: land
- check: far_levels_smoke
- remaining: run time being measured; far picture of a Meshy piece
- source: storage/topics/bugfixing-1224b/review-independent-49.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · f6b0d6e8e9e0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: f6b0d6e8e9e0
- verdict: land
- check: far_levels_smoke
- remaining: review 50 of the cheaper version eba62df529
- source: storage/topics/bugfixing-1224b/review-independent-49.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · eba62df529aa · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: eba62df529aa
- verdict: land
- check: far_levels_smoke
- remaining: picture after the landing
- source: storage/topics/bugfixing-1224b/review-independent-50.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Picture on main

Main 049c22b380, room 104477 from the player's own camera (pose -29.02:5.9:671.68, heading 39.7, pitch 14.3), hour 9: the elven walls and windows are whole, no dark shards; whole from nearer, from farther and at 320x200 too. Seen by the session Bugfixing: storage/topics/bugfixing-1224b/seen-1987-main.png. The gap in the tree trunk is FIX.2006. The landing named the ticket only as Root, so the next branch names it with Fixes.

## Audit against git 2026-12-27

Checked against git: 5f5ed88d93 (fix/far-models-1227b) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Queued at Orga Small, gate passed.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
