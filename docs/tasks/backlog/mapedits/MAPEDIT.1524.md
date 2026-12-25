---
id: "MAPEDIT.1524"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "69cd50f9fd64fc34c3e7588dc6707c53"
requested_at: "2026-12-23T20:44:50Z"
verification: {"visual": "119318 reads as a glacier's mouth, with ice on the floor"}
topic_plan: "self"
fast_check: "place_cover_smoke"
deep_check: "quick_gate --landing"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "MAPEDIT.1524 session", "Mapedit workers session", "Mapedits", "ef7026b0-e5cf-4325-81eb-8e74d7d84378"]
landed: "81c8f7b3f120 2026-12-24"
review: {"reviewer": "fresh review agent", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "397b94796dca", "verdict": "land", "check": ["place_cover_smoke"], "remaining": "Patches can reach up to about 3 units past their room, hang over drops, and be drawn for rooms hidden under a miniature's shell; the glacier look of 119318 is not done", "source": "storage/mapedit-batch/1223/reports/review-1524.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "81c8f7b3f120 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1524 — Mmmm, why is terrain like this in the mountains? What is it?

## Request and captured context

```json
{
  "context": {
    "current_room": "119318",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119318"
  },
  "created_at": "2026-12-23T20:44:50Z",
  "description": "Mmmm, why is terrain like this in the mountains? What is it?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 169804,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355.4,
      "looking_down_degrees": 43.8,
      "position": [
        5618.02,
        24.95,
        1721.18
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "69cd50f9fd64fc34c3e7588dc6707c53",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -141
        ],
        "frame": "space:a-space-in-the-ancient-broken-road-1",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-space-in-the-ancient-broken-road-1",
        "position": [
          377,
          -141,
          0
        ]
      },
      "key": "mume:11288230",
      "map_id": "119318",
      "mmapper_cell": [
        377,
        -141,
        0
      ],
      "name": "Before a Crevasse"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-23T20:45:02.374Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 355°, almost straight up the map), tilted about 44° down from a height of about 25 units. The player stands near the lower-centre of the view, marked by a cyan ring, inside room 119318 "Before a Crevasse" (the viewed and current room).

**2. What is drawn:**
- **Ground:** Brown-grey cracked earth in polygonal plates covers the whole room. It is dry-looking, not icy.
- **Ice:** Pale white crystal spikes stand on the far left and along the left edge, south-west of the player.
- **North (far):** A ridge of brown rocks, dark shrubs and green grass tufts runs diagonally from upper-left to centre-top. A large pale grey boulder sits just north of the player, with orange-brown rocks beyond it.
- **East (right):** A tall, dense cluster of boulders forms a rock wall on the right side. A dark cave opening sits in its west face, at about mid-height and right of centre.
- **South (near):** Several rounded boulders and a dark brown shrub clump lie south of the player.
- **Props and figures:** Dead brown shrubs are scattered across the ground. No other figures or labels appear in the 3D view.

**3. What looks wrong against the request:** The request asks what this terrain is, so it does not name a defect. The room text says it is a glacier edge with an icy crack, but the picture shows mostly brown rock and dry cracked earth. The ice shows only as the white spikes on the left. The "rubble and blocks of ice" are drawn as orange-brown stone, not ice.

Also seen: the right panel lists "Missing: crevasse across the valley east" and "glacier edge", so the crevasse and glacier geometry are not drawn. The "ice deep ground" is drawn as brown earth, not ice.

**4. Likely pieces:** Room 119318 "Before a Crevasse" (confident, it is the only captured room). The ground texture and the missing crevasse/glacier pieces are the most likely subjects (moderately confident). This is a guess: the player may be asking only why a mountain-style rock terrain looks this way, which needs no change.

_Read at intake on 2026-12-24 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- 119318 reads as the mouth of a glacier: pale ice lies on the rock floor, lightly and graded, never an opaque sheet.
- Ground patches (ice, snow, mud, moss and the rest) are seen from above wherever a room's words lay them.
- The user has seen pictures of it before it lands.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1524.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Triage 2026-12-24 (Mapedits)

A glacier room (its words: glacier, blocks of ice) is drawn as cracked brown mud with rust-coloured boulders, white ice spikes only at the edge. The user's words: why is terrain like this in the mountains? Seen at dusk, offline. Related: MAPEDIT.846 (whether 119318's level joins the instance), still the user's decision.

## Independent review 2026-12-24 · 397b94796dca · fresh review agent

- reviewer: fresh review agent
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 397b94796dca
- verdict: land
- check: place_cover_smoke
- remaining: Patches can reach up to about 3 units past their room, hang over drops, and be drawn for rooms hidden under a miniature's shell; the glacier look of 119318 is not done
- source: storage/mapedit-batch/1223/reports/review-1524.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
