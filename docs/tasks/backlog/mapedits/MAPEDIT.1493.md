---
id: "MAPEDIT.1493"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "599f0b7dfe395d856116a15bb560dcb6"
requested_at: "2026-12-19T23:42:18Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare bridge deck and ditch elevations with the approach profile and room text."
deep_check: "Revisit 117068 at the reported camera and from adjacent rooms after exit and return. The bridge spans a visible dike connected to the surrounding defensive line. Both approaches remain passable."
track: "House kit track"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "98eadd96-ad25-5797-8023-ee0843e66119", "House Kit", "House kit", "Tickets Verification", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "75eaca60e239 2026-12-25"
landed_work: "7b89bb9e8399"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1493 — Where is the dike, though?

## Request and captured context

```json
{
  "context": {
    "current_room": "117068",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117068"
  },
  "created_at": "2026-12-19T23:42:18Z",
  "description": "Where is the dike, though?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 97254,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 12.7,
      "looking_down_degrees": 37,
      "position": [
        3547.97,
        15.12,
        1268.91
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "599f0b7dfe395d856116a15bb560dcb6",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -113
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          248,
          -113,
          0.130434781312943
        ]
      },
      "key": "mume:442926",
      "map_id": "117068",
      "mmapper_cell": [
        248,
        -113,
        0
      ],
      "name": "Small Bridge over a Dike"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:42:24.112Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost due north (heading 12.7°, slightly east), tilted down 37°, from a high vantage point behind and south of the bridge. The viewed room is 117068, "Small Bridge over a Dike". The player's figure stands on the bridge, marked by a cyan ring, and faces away from the camera.

**2. What is drawn:**
- **Centre:** A long wooden plank bridge runs north–south with dark brown railings on both sides. Its near end is at the bottom of the frame.
- **Ground:** Pale grey-green earth surrounds the bridge. A dirt track curves in from the top centre and passes under the bridge's far end, and another dirt track shows at the bottom.
- **Left (west), far:** A large dark blue-black area looks like water or deep shadow. It sits behind a row of olive hedge that runs north–south beside the bridge.
- **Right (east):** A pale wooden split-rail fence runs diagonally, with olive bushes beyond it.
- **Edges:** Low brown strips (possibly walls or kerbs) appear at top left and right. A grey stone-like shape sits in the bottom-left corner.

**3. What looks wrong:**
- The request asks where the dike is. The room name says the bridge crosses a dike, but no dike is clearly drawn. The only water is the dark area on the west side, behind the hedge, not under the bridge. Nothing visible under the planks suggests a channel or embankment.
- The ground beneath the bridge is flat, the same pale earth as elsewhere, so the bridge seems to span dry ground.
- Also seen: the brown strips at top left and right look like flat slabs, and the grey stone shape at the bottom left is unclear.

**4. Likely target:** Room 117068 ("Small Bridge over a Dike"), the viewed room. I am fairly confident (about 80%) because it is the only captured room and the bridge is the central object. The water area to the west is the most likely candidate for the dike, though I am unsure of this (about 50%).

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The bridge spans a visible dike connected to the surrounding defensive line. Both approaches remain passable.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The room bed lay 4.5 m below the bridge while the active frame covered it at deck height. The frame now cuts the channel and retains the two approaches. Check both ends visually.

2026-12-20 local prototype Checked storage/bree-storey1/dike.png, north.png and south.png at f3a577b0b0. Under the deck the bed is visible with sloped banks and soil. Both approaches meet the deck. This is a local crossing, with an angular bank and abrupt edges still visible in the landscape. The complete dike is outstanding.

2026-12-20 local prototype, pending review. Measured bridge deck 0.60 m, dry bed −3.92 m. The reported camera shows sloping banks at <storage>/bree-slope1/1493.png. The new shared step faces remove the triangular gap beside the fence seen in <storage>/bree-soil1/dike.png. The side view is still obscured by foreground roofs.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1493.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Previous preview measured deck 0.60 m and dry bed minus 3.92 m. Check both approaches and the dike beyond the bridge. Keep individual visual acceptance pending.

## Note 2026-12-21

Pictures on main f8f05de054, 2026-12-21, original camera, read by the lead and by an independent reviewer. PART: two pits beside the bridge that end abruptly, no continuous dike. To goal 2.

## Note 2026-12-22

Built on fix/dike-review-1222 @ d9e06ab38b and reviewed twice (review-dike.md): one dry dike along the hedge, under the whole bridge 117068, inside and outside. Missing: the run west of 117067 that its words describe. No single row of the layout solves it; five rooms (117067 and the stack 117644 to 117647) at another width would, with a new line for the dike. The user decides after seeing it.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: there is still no dike: in 117068-player the timber bridge sits on flat lawn at both ends and nothing dug runs under or beside it, and 117068-overview shows the bridge between two flat grass plots with no ditch or bank along the hedge.

Look at: room 117068, the ground under and beside the bridge along the hedge, eye height and from above

Pictures:
- <storage>/verify-queue/deepseek-1224/b18/MAPEDIT.1493/117068-player.png
- <storage>/verify-queue/deepseek-1224/b18/MAPEDIT.1493/117068-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: no dike at 117068: the timber bridge lies on flat ground, nothing dug under or beside it. The dike code is on main and the world was rebaked, so start by finding why it draws nothing here.

## Note 2026-12-24

Re-fix 2026-12-24. Cause: the dike IS in frame_land.bin and drawn under 117068 and on east/south along the hedge, but its top has the same soil colour and smooth normals as the grass, so it reads as flat lawn; west of the bridge there is none, because rooms stand there (Note 2026-12-22, five rooms at another width, the user decides). Change: the bake gives dry dug points face BANK (frame_land.py make), the client draws those tops bare earth (frame_land.gd soil_at). Geometry and exits unchanged; the western run is still missing. Unchecked: nothing run (no tests, import, Godot, bake or screenshots; machine held), GDScript not parsed, needs a rebake of step 7s (side pieces, 99 s listed) and the steps reading frame_land.bin; outputs that change: frame_land.bin face plane of fosse towns (space:bree); heights, kinds, water, storey, side_pieces.bin, side_ways must stay equal. Screenshot must show a dark earth ditch under the bridge running on east/south along the hedge, both approaches intact.

## Note 2026-12-24

The user to the verification session, 2026-12-24, on the question of running the dike west of 117067: "this one is also for house kit session and likely done". House kit decides; check whether it is already done. Unrun work: mapedit/refix-b-1224 @ b3af351791 draws the existing dike as bare earth; nothing west of the bridge.

## House kit, 2026-12-24: not done yet, taken over

Checked by House kit: not done. (1) The dike is dug but its bed and banks are coloured like the lawn, so nobody sees it. The cure is b3af351791 (dry dug ground drawn as bare earth); it is not in tonight's package nb1224c, needs the next bake. (2) The run west of the road at 117067 is no longer open: FEAT.739 (6a107e67c7) moved the road rooms 117070 and 117067 east and closed the ditch, 3.6 m deep, round the whole town; it still has to be seen in the game. Next: House kit carries b3af351791 on feat/city-miniatures-1224 with its Bree pictures (117068 and 117067, eyes and above), then review and the next bake. The ticket stays open until the picture shows it.

## House kit, 2026-12-24: the cure narrowed

b3af351791 as written would also draw natural river banks brown in every frame, because they carry the same face. The dike gets a face family of its own on feat/city-miniatures-1224, with a test that natural banks and towns without a dike stay as before. By reading; nothing run yet.

## House kit, 2026-12-24: cure built

Built on feat/city-miniatures-1224 @ 84cee714ba: dry dug dike ground has a face family of its own (dike) and is drawn as bare earth; natural banks unchanged. Python tests pass, the new test fails without the change. No Godot, no picture yet. Needs the land step of the next bake; then pictures at 117068 and 117067.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
