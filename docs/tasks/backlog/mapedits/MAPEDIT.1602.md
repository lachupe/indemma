---
id: "MAPEDIT.1602"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Pull"
request_id: "f8fe07292726bcca6886ac76f78ac4ea"
requested_at: "2026-12-29T00:02:12Z"
reporter: "86c4c606"
verification: {"visual": "In 5110 the bridge ends inside the room; nothing leads out through the closed south side, and the ways north and east are open."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
review: {"reviewer": "independent reviewer of the bridge trim", "model": "opus", "day": "2027-01-01", "sha": "45910246ab12", "verdict": "land", "check": ["bridge_arch_smoke"], "source": "<storage>/topics/town-reports-1231/REVIEW-2499.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "7c9c9544-631c-59f0-8b4a-404938212f80", "Mapedit and map fixes", "Pull", "Ten map edits 1227"]
stage: "handed-over"
branch: "integration/mapedit-nonbake-0101@6c8b0bbb1eb8a2d41d0a3f6e5e0f2dda27f960fe"
worktree: "mume3d-me-greathedge"
stage_note: "ready for coordinator"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Pull", "machine": "archalpha", "worktree": "mume3d-me-greathedge", "branch": "integration/mapedit-nonbake-0101@6c8b0bbb1eb8a2d41d0a3f6e5e0f2dda27f960fe", "started": "2027-01-01T16:21:06Z"}
---

# MAPEDIT.1602 — there is no exit s

## Request and captured context

```json
{
  "context": {
    "current_room": "5110",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5110"
  },
  "created_at": "2026-12-29T00:02:12Z",
  "description": "there is no exit s",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 148764,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.4,
      "looking_down_degrees": 39.2,
      "position": [
        3743.72,
        36.43,
        967.04
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f8fe07292726bcca6886ac76f78ac4ea",
  "rooms": [
    {
      "authored": {
        "centre": [
          260,
          -93
        ],
        "frame": "space:weathertop-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          260,
          -93,
          0
        ]
      },
      "key": "mume:14269026",
      "map_id": "5110",
      "mmapper_cell": [
        260,
        -94,
        0
      ],
      "name": "Bridge across the Fissure"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:02:18.953Z"
  }
}
```

## What the picture shows

**View:** The camera stands above and south of the room, looking north (heading about 0 degrees) and tilted down about 39 degrees. It is high above the floor. The viewed and current room is Bridge across the Fissure (map id 5110).

**What is drawn:**
- **Centre, north (far):** A wide grey-brown flagstone floor fills the middle of the view. A brick wall with a stepped top runs along the far (north) edge.
- **Left (west) and right (east):** Tall pale stone walls line both sides of the floor and run toward the viewer.
- **Near (south), centre:** A narrow stone causeway runs down toward the bottom of the frame. It has low pillars or posts at its near end, and the walkway continues past the bottom edge. It does not end in a wall.
- **Near, centre:** The player figure stands on the causeway. A "W" label is drawn above it.
- **Right side, mid-distance:** A "D" label sits near a small orange lantern or torch on the right edge.
- **Left side:** A dark boulder or stalagmite lies against the wall.
- **Surroundings:** Dark rock fills the background on all sides. The top-right minimap shows the surrounding rooms.

**What looks wrong against the request:** The request says "there is no exit s", which most likely means the room has no south exit and one should be there. The room's listed exits are only north and east. In the picture, the causeway runs open toward the south edge of the view with no wall or door across it. Its near end is not closed, so it looks like an unmapped south opening.

**Also seen:** The "D" label and the lantern are not clearly exits, so they may be a down exit or simply a prop. The pillars at the causeway's near end are not fully legible.

**Likely target:** Room 5110, Bridge across the Fissure (map id 5110). I am fairly confident about the room, because it is the only captured room and the viewed room. I am moderately confident about the missing south exit on the causeway, since that is my reading of the open passage toward the camera. The "s" in the request is cut off, so it might be a partial word, but "south" fits the picture.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In 5110 the bridge ends inside the room; nothing leads out through the closed south side, and the ways north and east are open.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1602.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of mapedit/last-1229@7a0509cf91 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1602, m1602e: the deck still runs to the closed south wall; the ticket was never fixed (storage/mapedits-1229/notes-A.md). In work now.

## Independent review 2026-12-31 · 3e72f95a1e8f · independent reviewer a2b12de4c90013d2c

- reviewer: independent reviewer a2b12de4c90013d2c
- model: opus
- day: 2026-12-31
- sha: 3e72f95a1e8f
- verdict: hold
- check: bridge_arch_smoke
- remaining: no landing on a stub (37835); the shelf's foot in 37442 hangs; no test run at this SHA
- source: <storage>/topics/mapedits-1231/REVIEW-1602.md
- holders: independent reviewer a2b12de4c90013d2c
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2026-12-31 · cf5fd72be076 · independent reviewer a2b12de4c90013d2c

- reviewer: independent reviewer a2b12de4c90013d2c
- model: opus
- day: 2026-12-31
- sha: cf5fd72be076
- verdict: land
- check: bridge_arch_smoke
- remaining: the changed smoke has never run: run it and four bridge smokes at this SHA, and picture 5110, after the bake
- source: <storage>/topics/mapedits-1231/REVIEW-1602.md
- held_by: independent reviewer a2b12de4c90013d2c
- answers: Moria rooms are out of the rule on the user's word, so no stub and no hanging foot in 37442; the smoke run follows after the bake
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Pictures of 5110

Taken 2026-12-31 on integration/mapedit-nonbake-1231b @ 731735053e: the deck ends on a rock ledge inside the room at the closed south wall, and the ways north and east are open. Sent to the user. Left: the landing gate with the bridge smokes.

## The user's decision, 2026-12-31

On the pictures of the bridge ending on a rock ledge at the closed south wall, the user said: "No, why don't we make a L shaped bridge instead?" So the bridge comes from the north side, turns in the middle of the room and goes out east (the room's only two ways); no deck, stub or ledge to the south. The ledge is dropped.

## Independent review 2027-01-01 · 62e6430a5b92 · a46b9d2f6b83db4e7

- reviewer: a46b9d2f6b83db4e7
- model: opus
- day: 2027-01-01
- sha: 62e6430a5b92
- verdict: land
- check: bridge_arch_smoke
- remaining: one picture of the elbow from the side; landing gate with the bridge smokes
- source: <storage>/topics/mapedits-1231/REVIEW-1602-L.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2027-01-01 · 45910246ab12 · independent reviewer of the bridge trim

- reviewer: independent reviewer of the bridge trim
- model: opus
- day: 2027-01-01
- sha: 45910246ab12
- verdict: land
- check: bridge_arch_smoke
- source: <storage>/topics/town-reports-1231/REVIEW-2499.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d
