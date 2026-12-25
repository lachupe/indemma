---
id: "MAPEDIT.1477"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "619293b0ab662b44efbc05299a9bebcd"
requested_at: "2026-12-19T23:28:40Z"
verification: {"visual": "Inspect 117097 east and 117063 west, both transitions and return at near and far distances."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Count town owners and fit transformed bounds to the socket, gate openings and approach clearances."
deep_check: "Inspect 117097 east and 117063 west, both transitions and return at near and far distances."
landed: "cc159cf77cc9 2026-12-22"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_lab_bree.py", "small_town_smoke"], "remaining": "117063 side has no picture", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "cc159cf77cc9 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 cc159cf77cc9 e48341fdc53873ca the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
closed: "2026-12-25"
superseded_by: "MAPEDIT.1533"
---

# MAPEDIT.1477 — I like the miniature, but it seems to be at the wrong place? And the eastern one takes space as well

## Request and captured context

```json
{
  "context": {
    "current_room": "117097",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117097"
  },
  "created_at": "2026-12-19T23:28:40Z",
  "description": "I like the miniature, but it seems to be at the wrong place? And the eastern one takes space as well? Also, the grey piece unterneeth has to go. Plus the grey slab below the miniature also has to go. We have special places solution how to prepare the socket and land the gem - use it",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 246852,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.3,
      "looking_down_degrees": 35,
      "position": [
        2978.85,
        36.85,
        733.22
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "619293b0ab662b44efbc05299a9bebcd",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -78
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
          212,
          -78,
          1.07591712474823
        ]
      },
      "key": "mume:9090033",
      "map_id": "117097",
      "mmapper_cell": [
        212,
        -78,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:28:48.403Z"
  }
}
```

## What the picture shows

**1. View:** An elevated, north-facing aerial camera (heading about 1.3°, nearly north) looking down about 35° at a village. The label "Bree" floats over the centre-right of the scene. The captured room, Old East Road (map 117097), is probably not the room in view: its display position (212, -78) is far from the camera position (2978, 36, 733). Treat the view as a general look at the Bree area, not a confirmed look at that room.

**2. What is drawn:**
- **Centre:** A dense cluster of small orange, brown and blue-roofed houses sits on a dark grey base, extending west and south-west of centre.
- **East of the cluster:** A two-storey building with a dark roof and a pale stone lower floor, with a dark brown wooden upper storey. Further east are two tall, narrow, dark gabled buildings. The taller one is at upper-right of centre, and a larger dark one lies just south-east of it.
- **South-east:** A low, flat dark grey shed or slab (about x 1035–1120, y 555–600) runs along the bottom edge of the eastern buildings.
- **Below the village:** A low grey piece (about x 920–960, y 580–600) sits under the cluster's south edge.
- **North-west:** A grey wall-like slab with stacked sacks or barrels (about x 580–740, y 390–440).
- **Far east:** A fenced, pale grey paved rectangle with small posts and figures (about x 1290–1550, y 370–460), with a few trees around it.
- Surrounding terrain is grassland, scattered trees, dirt roads and a dark grey road to the north-west.

**3. What looks wrong against the request:**
- **Miniature:** The request says the miniature is misplaced. The most likely candidate is the stone-and-wood building at the centre-right of the village. I cannot confirm this from the image alone.
- **Eastern one:** The two tall dark gabled buildings on the east side are probably the "eastern one" that takes up space.
- **Grey piece underneath:** Most likely the low grey piece south of the village, or the grey shed beneath the eastern buildings.
- **Grey slab below the miniature:** Probably the flat slab south-east of the stone building.
- **Also seen:** The request's "special places" socket and gem details are not visible in the picture.

**4. Likely target:** Room 117097 (Old East Road) is the only captured room, but the picture does not clearly show it. Which pieces are meant is a guess (moderate confidence for the eastern buildings and the grey slabs, low confidence for which building is the "miniature").

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- One town occupies gem.bree. Replace its old houses, preserve gatehouse, hedge, ditch and both passages. No second footprint on either road, grey piece, slab, floating or buried houses. Preserve local terrain finish and hill.

### Investigation, 2026-12-20

Old East Road 117097 shows the new miniature west of the existing town. The baked gem.bree is laid and drawn at (213, -78), size 15 × 15, with a gatehouse and five house parts. PortalIcon also accepts a generated city for space:bree. Trace both grey surfaces independently.

See [House kit acceptance](../../../plan/house-kit-track.md#topic-acceptance).

## Processing and acceptance

Keep with the held Bree prototype for diagnosis. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1477.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Study and coverage checkpoint, 2026-12-21

Bree's declared western way was absent from the resolved exterior's room list. This affects the approach and which exterior draws on that side. Prototype 36f28a68d1 fixes the shared lookup. No visual pass. Compare both original roads, the hill, perimeter, crossings and terrain contact. Check specifically for any second icon and both reported grey surfaces. Keep FIX.773 dike visibility separate.

## Note 2026-12-21

Prototype 09fbb5cb82 adds the east humpback span witnessed in 117068 inside the same bed. West 117096 is a hedge cut before 117095 timber gate. Use 5df46ccd0d gem_shots.py bree --perimeter 117097 117063 --plan-only on the trial and serial capture after clearance. Compare both roads, dike continuity W/S/E, closed northern hedge, bridge ends and gate to main. Both approaches, return and single owner remain unverified. Blocked by freeze d7e0ce9f63ba.

## Note 2026-12-21

User re-confirmed both icons and the grey basement under the newer one. Prototype d157939b76. Reviewed original picture. West portal independently accepted HouseKitCrown while the east socket kept five old parts. Socket now owns both road views, refuses partial replacement, keeps original houses on old data, swaps the five house parts on matched dual-gate data. Regenerated 44 above-ground groups with their own supports and 1.5 clear lane, no road portal or slab. Highbluff under-rock rooms and separate taphouse frame left out. Godot structure smoke 714 passed, including transformed bounds and both way lookups. Still requires approved trial, views both ways and live transitions. Keep open.

## Note 2026-12-21

Isolated on fix/bree-miniature-1221 at 2956ba0404 from win1221r. Both roads present in release terrain data. Single enclosure and east bridge separate commits. 22 Python tests, 994 Godot checks passed. Not in active bake. Verify both approaches and grey plinth before closure.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows room 117063 or its west side, so the western miniature/socket transition and the return at near and far distances cannot be checked; the queue only has 117097 player, side-east, down and overview.
Missing view: room 117063, west side, near and far at eye height, plus the return transition to room 117097 east
Capture plan: 82589811601f9a60b8c17fd801973fdc623bfa6894cc23f60bc47c30b929631a

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_lab_bree.py, small_town_smoke
- remaining: 117063 side has no picture
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Superseded 2026-12-25 by MAPEDIT.1533

A fresh request on the same room (MAPEDIT.1533, 2026-12-25) carries its ask; the page shows the new one only (FIX.791 step 6).
