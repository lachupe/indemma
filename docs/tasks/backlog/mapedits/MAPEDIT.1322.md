---
id: "MAPEDIT.1322"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "971eef0a15f1ffbfc7636a631d7922e6"
requested_at: "2026-12-01T20:32:07Z"
landed: "9035bd75911a 2026-12-03"
covered_by: "FIX.793"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1322 — there is no exit north

## Request and captured context

```json
{
  "context": {
    "current_room": "116659",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116659"
  },
  "created_at": "2026-12-01T20:32:07Z",
  "description": "there is no exit north",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 212512,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1.7,
      "looking_down_degrees": 39.2,
      "position": [
        3035.7,
        47.44,
        -53.44
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "971eef0a15f1ffbfc7636a631d7922e6",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -29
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
          216,
          -29,
          2.76579475402832
        ]
      },
      "key": "mume:3487149",
      "map_id": "116659",
      "mmapper_cell": [
        216,
        -29,
        0
      ],
      "name": "Reedy Plains near a Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T20:32:17.045Z"
  }
}
```

## What the picture shows

**View**

The camera looks roughly north (heading 1.7°) from high above and behind, tilted down about 39°. The player is the small figure with a cyan ring near the centre-bottom, standing on grass. The viewed room is most likely "Reedy Plains near a Hill" (116659), but the captured display position (216, -29) is in a different frame from the camera position, so this link is a guess.

**What is drawn**

- **Ground:** sandy tan dirt, with patches of grass in the middle and a field of yellow crops at bottom-left. Thin pale lines mark room edges across the ground. A pale line runs east-west about one room north of the player.
- **North of the player:** a tall, thin standing stone slab runs north from about the middle of the view, next to a small ruined block (the label "Fornost" sits above it). A large dark dead tree stands further north.
- **East (right):** a grey rock mound or cliff face, and a fortified stone building with an arched doorway and a round tower. Another tall stone tower stands at top-right.
- **West (left):** a boulder field and rocky slopes.
- **South (bottom):** a stacked wooden crate or plank pile at bottom-centre, a dark bush, and a cobbled patch at bottom-right.

**What looks wrong against the request**

The request says there is no exit north. The thin standing slab and the pale room-edge line lie directly north of the player's tile. The picture does not show a clear opening there, so the north side looks closed. Whether a missing exit or a wrong wall is the problem cannot be settled from the image alone.

Also seen: the tall slab looks like a free-standing wall or pillar rather than a room wall, and the two ruined blocks beside it are unclear.

**Likely target**

Room 116659 "Reedy Plains near a Hill" (the viewed and current room), moderate confidence. The north edge of this room, where the slab stands, is the most likely point of the request.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (one owner per stretch; T4 "a hold names its taker"): the side is held by a miniature, house model, gem or instance icon that does not span it, and nothing closes the rest. Fix it there, not per room; close this map edit when that ticket's verification on this room passes. Filed 2026-12-02 from the root-cause folder (storage/rootcause-2026-12-02, the doors analyst's REQ list).

## Acceptance 2026-12-02: broken

The user's words (tools/accept.py, 2026-12-02-2339.json):

> Nothing change, the exit to the north still looks completelly open. Let fable TAKE this ticket and FIX this ticket.
## Second root cause (2026-12-02, after the user's "Nothing change, the exit to the north still looks completelly open")

The first fix (FEAT.271 plot, phase A) turned the line into a plot's course "past the spans its taker stands on". The taker of this line is
`gem.fornost-ruins`, and a gem's taker was its socket's whole rectangle (`bake/side_takers.py`, the old `gem_box()`): 10 of the line's 16
units were held for the gem's south face. That gem is built from parts and its hand row leaves that face open ("The east side toward the
castle hill and the south side are open"): the nearest part is a roofless house 5 units north of the line. So the bake laid bushes on the
3 units at each end and nothing on the middle.

The class, on the release of 2026-12-02 (a dry run of the side pass, before and after; T0 0 both times): 12 sides of 12 rooms change.
- 6 gain a course where a face of a gem's rectangle with nothing on it had been held: this one, 117986 north (Bree's hedge ring stands in
  from its corners), 5050 south, 5051 south and 5074 west (the Old Castle of the Lone-lands, drawn at 0.49 of its measure and held at 1.0),
  7136 west (Rivendell's house). Four of them were held whole and had no piece at all.
- 6 lose pieces that stood under or against a model: the same function ignored the row's `scale`, so the dwarven guard tower (drawn at
  1.4) held too little and a full course ran through it (262 south, 89 north, 264 west); 116754 south, 11432 south and 15660 south lose
  the pieces before a part that now counts.

Fix, at the owner of `side.taker_spans`: `side_takers.gem_boxes()` gives what a gem stands on the land, at the scale and turn the game
draws it: its model's rectangle (a row with a `piece`), its ring's runs less their open stretches (a row with an `enclosure`), and each
part standing `CLOSE_H` or taller (the hand's pieces and the curtain's wall runs). A gem built from parts with no ring is no longer its
socket's rectangle. `gem_box()` is deleted and forbidden in the registry. One more rule in the side pass: a building's own kit wall on a
plot line is laid whatever covers the line outside it (as `side_city.gem_keys()` already says for a gem).

Design call (Fable's, the user away): the side's closer stays phase A's yard, the side's own family as one built line. Here the family is
wood (the words: "dotted with large quartz rocks, and juvenile oak trees"), so a hedgerow runs the whole 16 units along the side's course.
A rise of the land was not chosen: the room is "flat ground" and the ruins' bed north of it stands at the same level.

Left as it was: a part one walks on (a stair flight, a footbridge) still counts as a closer where it stands tall on a line; the piece records
carry no mark for it and the old rectangle held those stretches too.

Not verified: the look. Nothing was baked or captured (workers do not bake; a capture was running). The dry run lays 17 hedgerow pieces
along the whole line, T0 0.

## Verification 2026-12-03: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> No: the north side of 116659 has only a low, gappy line of scrub bushes; at eye height (116659-side-north) the sandy lane still runs on north between the ruin walls and beside the cliff, so the exit still reads open, the same complaint as before.

Pictures:
- <storage>/ticket-shots/q1/MAPEDIT.1322/116659-play-north.png
- <storage>/ticket-shots/q1/MAPEDIT.1322/116659-side-north.png
- <storage>/ticket-shots/q1/MAPEDIT.1322/116659-overview.png
- <storage>/ticket-shots/q1/MAPEDIT.1322/116659-close.png

## Map-edit package 2026-12-21

One part belongs to FIX.375; see its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 116659 and 116657 both 11.13 (HS.1064); north 10 thicket + 6 tuft over 16 m; FIX.375 in bake; the gappy course was FIX.793 (open) Owed: a picture after the next bake (look: m1322:116659:side:north).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
