---
id: "MAPEDIT.1815"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "bugs-lorien"
request_id: "d27a74c8c2dcb20f36bcd8fa9c5fbde0"
requested_at: "2026-12-30T21:46:08Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "bfc1280a2243 2026-12-31"
review: {"reviewer": "lorien-reviewer-2", "model": "opus", "day": "2027-01-02", "sha": "62096dfa0e09", "verdict": "land", "check": ["test_flet_deck.py"], "source": "fresh agent, twice: 0970f2b967 and the tip; boards and rims rebuilt byte for byte, no doubled plane in a deck, picture from the request camera whole", "topic": {}, "recorded_by": "5c235dbf-c890-43d7-a356-d05fe72d88a6"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "5c235dbf-c890-43d7-a356-d05fe72d88a6", "Mapedit and map fixes", "bugs-lorien"]
stage: "handed-over"
branch: "fix/lorien-nobake-0102@62096dfa0e"
worktree: "mume3d-bugs-lorien-0102"
stage_note: "Reviewed land at the tip. Landing gate: 5 of 7 smokes, 33 of 34 python modules; the reds (far_levels_smoke rivendell_small, old_kit_smoke and test_old_kit_list 101801) are not touched by the branch; plain main fails far_levels on the same check and test_old_kit_list on the same room on that machine. handover_check refuses for those and for the store's own-rock files."
assignment: {"session": "5c235dbf-c890-43d7-a356-d05fe72d88a6", "name": "bugs-lorien", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bugs-lorien-0102", "branch": "fix/lorien-nobake-0102@62096dfa0e", "started": "2027-01-02T11:04:24Z"}
---

# MAPEDIT.1815 — here the platforms flicker

## Request and captured context

```json
{
  "context": {
    "current_room": "22031",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "22031"
  },
  "created_at": "2026-12-30T21:46:08Z",
  "description": "here the platforms flicker",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 250350,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.7,
      "looking_down_degrees": 45.8,
      "position": [
        6385.13,
        103.88,
        1755.55
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d27a74c8c2dcb20f36bcd8fa9c5fbde0",
  "rooms": [
    {
      "authored": {
        "centre": [
          424,
          -139
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          424,
          -139,
          1
        ]
      },
      "key": "mume:854190",
      "map_id": "22031",
      "mmapper_cell": [
        424,
        -136,
        0
      ],
      "name": "A Flet"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:46:15.727Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks north (heading 349.7°, nearly due north) from high above, tilted about 46° down, with a 40° field of view. The player stands in or views room A Flet (map id 22031), a treehouse-like flet on a large grey tree. The exits line reads east, south, west, down.

2. **What is drawn:**
   - **Ground:** Green grass with a pale dirt path curving across the upper half and along the right edge. The bottom centre-right shows a round, dark, patterned area on paved or stone ground, which may be the "Rug" named in the hover label.
   - **Trees:** Many tall grey trunks with yellow and some green foliage. The central trunk rises through the middle of the flet.
   - **Platforms:** Pale wooden plank platforms and walkways sit at several heights around the central trunk, on the left (west) and right (east), and in the lower foreground (south).
   - **Props:** A round stone or wooden dais sits left of centre, near the western platforms. A low fence or railing runs along the upper-left platform edge.
   - **Figures and labels:** No figures are visible. The only label is the "Rug" tooltip, which may not sit on the object it names.

3. **What looks wrong against the request:** The request says the platforms flicker. In the picture, the plank platforms on the south-east and east sides look stacked or overlapping, with edges at slightly different heights, which fits flickering from coplanar or overlapping surfaces. This is an inference from a still image; the flicker itself cannot be seen.
   - **Also seen:** The overlapping plank slabs at lower right, a grey-looking stone patch under the round rug, and the floating-looking platform ends at the upper right.

4. **Likely target:** Room A Flet (map id 22031), with the platforms around the central trunk as the likely pieces. I am fairly confident about the room, since it is the only captured room and the viewed room. I am less sure which platform pieces are involved, because the flicker is not visible in a still picture.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Seen from the request camera at 22031 the flet's platforms do not flicker: no two deck faces lie in one plane.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1815.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_roofs_seen_from_below.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2026-12-31: failed

The landing a293b5b0093c names it in a `Fixes:` trailer, but its rooms (22031) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1815): an unchanged room cannot pass, so it is open again.

## First review, 2027-01-02

Hold at 9dded3c863 by a fresh agent: crown-ring could not be rebuilt, the far levels check asked for 4 m detail that is only seen from kilometres, rim sides still lay over each other at the corners. All three changed in the next commit; a second look follows.

## Independent review 2027-01-02 · 62096dfa0e09 · lorien-reviewer-2

- reviewer: lorien-reviewer-2
- model: opus
- day: 2027-01-02
- sha: 62096dfa0e09
- verdict: land
- check: test_flet_deck.py
- source: fresh agent, twice: 0970f2b967 and the tip; boards and rims rebuilt byte for byte, no doubled plane in a deck, picture from the request camera whole
- recorded_by: 5c235dbf-c890-43d7-a356-d05fe72d88a6

## The proving picture, 2027-01-02

Picture from the request camera, room 22031: storage/topics/bugfix-0102/lorien/shots/after/flet.png on the test machine, sha256 2c7c6592fb93..., taken 10:49 with the branch at a5b0ca82ed. Its flet-deck.glb is the one of 49d4eb280e and is unchanged up to 62096dfa0e, the SHA handed over (the commit between changes only stand-in rows). To be seen: solid boards joined corner to corner, no open slits and no doubled faces. The fix changes the model assets/props/house_parts/lorien/flet-deck.glb, not baked room data. So the package must find room 22031 unchanged; that is expected and no reason to reopen. The proof is this picture and test_flet_deck.py. A still does not show flicker itself: the test holds that no two faces of the deck lie in one plane over each other.
