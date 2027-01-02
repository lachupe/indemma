---
id: "MAPEDIT.1828"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4caf59e915e6968a765e9358a2f0e2fa"
requested_at: "2026-12-30T21:53:43Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "Pull"]
landed: "aac63a04ea42 2027-01-02"
review: {"reviewer": "independent reviewer of the Lorien round", "model": "opus", "day": "2027-01-01", "sha": "4e1fd8734fb4", "verdict": "land", "check": ["test_lorien_rooms.py", "test_hand_flights.py"], "remaining": "lands with the bake; stair_trunks_smoke, miniature remade, pictures", "source": "<storage>/topics/town-reports-1231/REVIEW-LORIEN-ROUND.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "aac63a04ea42 2027-01-02"}
stage: "shots"
stage_note: "landed 2027-01-02; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the rest of the work: lands with the bake; stair_trunks_smoke, miniature remade, pictures; a review of what landed (3 commit(s) with changes after the judged 4e1fd8734fb4); the picture check (the request stores a camera)"
---

# MAPEDIT.1828 — What is this slab stair? we cannot use this crap model, really

## Request and captured context

```json
{
  "context": {
    "current_room": "21963",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21963"
  },
  "created_at": "2026-12-30T21:53:43Z",
  "description": "What is this slab stair? we cannot use this crap model, really",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 278328,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 35.8,
      "looking_down_degrees": 8.7,
      "position": [
        6335.55,
        1.55,
        1763
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4caf59e915e6968a765e9358a2f0e2fa",
  "rooms": [
    {
      "authored": {
        "centre": [
          422,
          -145
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          422,
          -145,
          0
        ]
      },
      "key": "mume:8901556",
      "map_id": "21963",
      "mmapper_cell": [
        422,
        -145,
        0
      ],
      "name": "Winding Path up the Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:53:49.218Z"
  }
}
```

## What the picture shows

**View:** The camera stands at ground level, about 1.5 units up, and looks north-east (heading about 36°, between north and east), tilted slightly downward (about 9°). The player is in Winding Path up the Hill (map id 21963), the current and viewed room, and the view is inside that room.

**What is drawn:**
- **Ground:** A grey-brown cobbled or flagged stone floor fills the foreground and lower right. Beyond it, olive-green grass slopes away toward the trees.
- **Slab stair (centre, slightly below the view):** Three stacked steps of smooth, flat tan/sandy block. The lowest step is widest and the top step is narrowest. The stair sits on a dark, rounded mound or shadowed bank on its left side, and grass tufts crowd its base. A tooltip labelled "Slab Stair" is drawn beside it.
- **Surroundings:** Tall pale grey trunks with yellow-gold foliage fill the background. Small shrubs and bushes sit between the trunks. Nothing else in the view looks like a wall, door, or building.
- **Overlays:** A chat/log window (mapedit ticket messages), a minimap showing the Lorien area, and a bug-report box reading "s slab stair? we cannot use this crap model, really".

**What looks wrong against the request:**
- The slab stair's blocks are plain, untextured boxes with hard edges and no sign of a worn or cobbled finish. They do not match the cobbled path they stand on, so the model reads as a placeholder.
- The stair appears to sink partly into the dark mound on its left, so its base does not sit cleanly on the ground.

**Also seen:** A dark shadow under the stair's left end and grass overlapping the bottom step look like clipping or a z-fighting artefact.

**Which room:** The request points at the slab stair prop in Winding Path up the Hill (21963). I am fairly sure of the room, since it is the only captured room and the stair is the object in the centre of the view. I am less sure which exact stair model or asset the request names, because the picture shows only the one prop.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Winding Path 21963 climbs on modelled steps, not on the slab stair.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1828.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_lorien_rooms.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2026-12-31 · 620dd8a96c97 · independent reviewer a8e63760ecce8d1a7

- reviewer: independent reviewer a8e63760ecce8d1a7
- model: opus
- day: 2026-12-31
- sha: 620dd8a96c97
- verdict: land
- check: stair_trunks_smoke
- remaining: none in code; the user's look at stairs 21963 and 21969 after the bake
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2026-12-31

21963 and 21969 on 731735053e: white stone steps with a balustrade in place of the slab stair. Right. (storage/topics/town-reports-1231/pics-main/stairs-21963.png, stairs-21969.png)

## Verification 2027-01-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the slab stair is gone, but the marble steps stand alone on level paving and grass and lead nowhere; the acceptance asks that the path climbs on them (21963-player, stairs-21969-full). The verifier passed the look; the session lead changed it to a fail.

Look at: rooms 21963 and 21969, the steps from the side, eye height

Pictures:
- <storage>/tmp/verify-0101b/tickets/MAPEDIT.1828/21963-player.png
- <storage>/tmp/verify-0101b/tickets/MAPEDIT.1828/21963-overview.png

## Independent review 2027-01-01 · 4e1fd8734fb4 · independent reviewer of the Lorien round

- reviewer: independent reviewer of the Lorien round
- model: opus
- day: 2027-01-01
- sha: 4e1fd8734fb4
- verdict: land
- check: test_lorien_rooms.py, test_hand_flights.py
- remaining: lands with the bake; stair_trunks_smoke, miniature remade, pictures
- source: <storage>/topics/town-reports-1231/REVIEW-LORIEN-ROUND.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
