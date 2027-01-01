---
id: "MAPEDIT.1620"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "961b437c826b9c673fd8427bdb7be356"
requested_at: "2026-12-29T00:21:16Z"
reporter: "86c4c606"
verification: {"visual": "From 7996 the dome over the valley is drawn every time and stays."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "7c9c9544-631c-59f0-8b4a-404938212f80", "Pull", "Ten map edits 1227"]
landed: "6c8b0bbb1eb8 2027-01-01"
landed_work: "6c8b0bbb1eb8"
review: {"reviewer": "independent reviewer of the roof distance", "model": "opus", "day": "2027-01-01", "sha": "6e5689927c5e", "verdict": "land", "check": ["far_ring_smoke", "frame_budget_smoke"], "remaining": "a picture from the request's camera after landing", "source": "<storage>/topics/town-reports-1231/REVIEW-1620.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "6c8b0bbb1eb8 2027-01-01"}
user_word: {"quote": "Screenshots look great. Close the tickets", "day": "2027-01-02", "source": "the user in the map edit session", "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2027-01-02"
---

# MAPEDIT.1620 — the dome was drawn like once and disappeared. it is real hard to get it to render.

## Request and captured context

```json
{
  "context": {
    "current_room": "7996",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7996"
  },
  "created_at": "2026-12-29T00:21:16Z",
  "description": "the dome was drawn like once and disappeared. it is real hard to get it to render.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 165558,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 23.6,
      "looking_down_degrees": 5.2,
      "position": [
        5792,
        5.73,
        -5.25
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "961b437c826b9c673fd8427bdb7be356",
  "rooms": [
    {
      "authored": {
        "centre": [
          388,
          -35
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          388,
          -35,
          1.47826087474823
        ]
      },
      "key": "mume:15593793",
      "map_id": "7996",
      "mmapper_cell": [
        386,
        -30,
        0
      ],
      "name": "Top of a Steeply Sloping Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:21:23.797Z"
  }
}
```

## What the picture shows

**View**
The camera stands high on the valley wall, looking north-north-east (heading about 24°, north up) and tilted about 5° down over the valley. The viewed room is 7996, Top of a Steeply Sloping Path, which lies on the rim above the river. The picture's centre is the valley floor, not the room's own tile.

**What is drawn**
- **Foreground, right and near:** large grey-tan boulders and cliff faces, with green moorland grass above them.
- **Left and near:** a river in the lower left with white foam at its banks, flowing across the view. Brown rocks sit along its edge.
- **Middle distance:** a grey-stone arched bridge or wall with a rounded arch. Beside it is a pale cream, multi-storey complex with flat tops and arched windows, in several blocks.
- **Centre:** a building with a brown-red pointed or conical roof, white walls and a tower-like top. This is the most prominent roof in the view.
- **Trees and bushes:** green conifers and deciduous trees across the valley floor and slopes.
- **Background:** pale blue hazy mountains and sky.
- **Labels:** none visible in the 3D view. The bug report text box is a UI overlay, not part of the scene.

**What looks wrong against the request**
The request says a dome "was drawn like once and disappeared". I cannot find a clear dome in this picture. The nearest candidates are the rounded arch in the middle distance and the conical roof in the centre, and neither reads clearly as a dome. If a dome belongs at the large white complex, it is not visible here, which fits "disappeared". I cannot say from the image what the dome should look like.

Also seen: the rooftops and walls near the centre look like they may overlap, and the cream building blocks appear partly sunk into the slope. These are guesses from the image.

**Likely pieces**
- The request most likely points at the large house or complex on the northern bank of the river. The room description places a "large house" there, and the viewed room is 7996. Confidence: moderate.
- The arched structure in the middle distance is a possible but less likely target. Confidence: low.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 7996 the dome over the valley is drawn every time and stays.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1620.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

The change now rides in the house kit branch as 7f15ec2fcd (integration/house-kit-bake-1229a); its copy on mapedit/last-1229 is reverted, so the roofs are generated once. No picture yet.

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of mapedit/last-1229@7a0509cf91 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Note 2026-12-30

Picture of main 39ef2040aa, room 7996 (orbit 24, distance 44): the glass dome is drawn in the distance with its ribs, partly behind a tree. A clear view at the reported camera (eyes, heading 24, a few steps apart) is still to be taken before this can be closed.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1620: from the request's place and heading the glass dome is drawn with its ribs.

## Picture check 2027-01-01: failed

Main 7905a77fa8, request's own camera: no dome is drawn. Earlier pictures from other places showed it, so it comes and goes. Cause being looked for.

## Independent review 2027-01-01 · 6e5689927c5e · independent reviewer of the roof distance

- reviewer: independent reviewer of the roof distance
- model: opus
- day: 2027-01-01
- sha: 6e5689927c5e
- verdict: land
- check: far_ring_smoke, frame_budget_smoke
- remaining: a picture from the request's camera after landing
- source: <storage>/topics/town-reports-1231/REVIEW-1620.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Closed by the user, 2027-01-02

> Screenshots look great. Close the tickets

Source: the user in the map edit session. Recorded by 2e348d3e-1bd7-53f9-a43e-a98404ee970d.
