---
id: "MAPEDIT.1342"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "79fcc15fe831818972d9b2548692f6ed"
requested_at: "2026-12-01T21:59:00Z"
implementers: ["6403b04e-c62a-49a2-ae8c-4093629084d1", "98eadd96-ad25-5797-8023-ee0843e66119", "Map edits: rock overhang 111518, Animal Pen 8343", "Mapedit tickets from Cloudflare", "Mapedits", "Tickets Verification", "d6fe6351-f916-4e1f-be8e-329aebfdbd7a", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "4fafb847b84b 2026-12-28"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1342 — a rugged slab of rock juts to the north and hangs above a charred valley above??? Is it above me?

## Request and captured context

```json
{
  "context": {
    "current_room": "111518",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111518"
  },
  "created_at": "2026-12-01T21:59:00Z",
  "description": "a rugged slab of rock juts to the north and hangs above a charred valley above??? Is it above me?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 180622,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 358.6,
      "looking_down_degrees": 35.5,
      "position": [
        9054.33,
        58.34,
        598.53
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "79fcc15fe831818972d9b2548692f6ed",
  "rooms": [
    {
      "authored": {
        "centre": [
          592,
          -69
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
          592,
          -69,
          4.06589651107788
        ]
      },
      "key": "mume:6742471",
      "map_id": "111518",
      "mmapper_cell": [
        611,
        -78,
        0
      ],
      "name": "Precarious Overhang"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:59:07.898Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks almost straight north (heading 358.6°) and tilts down about 35.5°. It stands high, with a field of view of 40°, and looks over the ground ahead. The player marker, a small figure with a cyan ring, sits near the bottom centre of the frame. The viewed room is 111518, "Precarious Overhang", but the marker's exact room is not certain from the picture.

2. **What is drawn:**
   - **Ground:** Dusty tan and grey-green earth, with darker mottled patches across the lower middle. Pale dirt paths run through it, one heading north-south through the centre and others running east-west.
   - **Mounds and hills:** Grey-green humps rise across the middle and left, with a larger conical mound near centre. Hills also slope down toward the right.
   - **Cliffs:** A tall grey cliff face runs along the top of the frame, north of the player, with boulders along its lip at top right.
   - **Vegetation:** Dark green trees line the far north edge and the upper right. Olive shrubs sit centre-right and centre-left.
   - **Rocks:** Grey and reddish-brown boulders are scattered throughout, many near the centre.
   - **Water:** A pale, bluish patch shows at upper right among the trees, possibly a stream or pool.
   - **Bottom-left:** A fenced compound with a wooden gate or palisade, several tents or shelters, and a small structure.

3. **What looks wrong against the request:** The request asks for a rugged slab of rock jutting north and hanging above a charred valley. Nothing in the frame hangs overhead. The only tall rock is the cliff face in the distance to the north, which sits ahead of the camera, not above it. The dark patches at lower centre could be the "charred valley", but they show no burn marks clearly.
   - **Also seen:** No gaps, floating pieces or grey slabs are obvious. The compound's fence edges look slightly jagged.

4. **Likely target:** The request most likely points at room 111518, "Precarious Overhang". The north cliff face is the best candidate for the "slab", but this is a guess. I am not sure whether "above me" means the camera or the player. The camera sits well above ground and looks down, so nothing overhead is in frame.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 111518 "Precarious Overhang" (Emyn-nu-Fuin, MOUNTAINS, data/map/rooms/111.txt) is a rock slab jutting north from a mountainside; its words say it "hangs above a charred valley far below". Exits: north 111517 (Foot of a Ridge), west 111519.
- Reply to the player: the slab is not over you. "Above" in the words means the slab hangs over the valley, which is far under it. You stand on the slab.
- The layout puts 111518 directly south of 111517 on the land (MAPEDIT.1156 / MAPEDIT.1148, done). The intake picture shows nothing overhead and no clear low charred valley under the slab edge.
- Not established from the repo: whether the land falls away far below the slab edge in a fresh bake. No picture checked by me.

### Remaining task

Confirm in a fresh capture from 111518 looking north that the land drops far below the slab edge (the "charred valley far below"); if the edge stands on flat land, file a land-height edit under FEAT.227 style cliff rules.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: room 111518 does not read as a rock slab jutting north over a charred valley far below. 111518-side-north (looking north at eye height) shows a level sandy path between grassy mounds running on into trees, with no edge or drop; 111518-player, 111518-play-north and 111518-close show the room as a sandy hollow among mounds and boulders; no charred valley is below its north side in any picture

Look at: room 111518, from its north edge at eye height looking north and down, showing the drop to the valley

Pictures:
- <storage>/verify-queue/deepseek-1224/b11/MAPEDIT.1342/111518-player.png
- <storage>/verify-queue/deepseek-1224/b11/MAPEDIT.1342/111518-play-north.png
- <storage>/verify-queue/deepseek-1224/b11/MAPEDIT.1342/111518-side-north.png
- <storage>/verify-queue/deepseek-1224/b11/MAPEDIT.1342/111518-up.png
- <storage>/verify-queue/deepseek-1224/b11/MAPEDIT.1342/111518-overview.png
- <storage>/verify-queue/deepseek-1224/b11/MAPEDIT.1342/111518-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: nothing reads as a slab jutting north over a charred valley; north of 111518 a level sandy path runs on between mounds into trees (111518-side-north). The user also asked whether the slab is above them: answer that with the fix.

## Note 2026-12-24

Re-fix, mapedit/refix-j-1224 @ 89ae94ff20 (pushed, not landed). Answer to 'Is it above me?': no, you stand on the slab. The room's words are 'juts from a mountainside to the north': the mountainside (walked exit to 111517) is north, so the slab hangs SOUTH over Burned Valley 111657. The Rework's and Verification's 'jutting north' conflicts with this; look south. Cause: the valley directly below was only 2.5 lower. Change: HS.1086 by_at_least 2.5 -> 7.0; 111518 ground is bare rock, no growth. UNCHECKED: tests, gate, bake, height solve (111658 must follow HS.1061), pictures. A picture must show, from 111518's south edge looking down, a rock slab and a deep drop to the charred valley.

## Independent review 2026-12-25 · 89ae94ff20 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 89ae94ff20
- verdict: land
- remaining: bake; height solve; picture from 111518
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: no rugged slab juts or hangs over a charred valley; 111518 is flat ground edged with boulders above a tree-covered hollow (111518-side-south)

Pictures:
- <storage>/verify-queue/refix-1227/MAPEDIT.1342/111518-side-south.png

## Note 2026-12-27

2026-12-27, not re-fixed: needs a form that does not exist, FEAT.813.

## Independent review 2026-12-27 · 2d566aa76cb0 · indemma-reviewer-a3ae2d44

- reviewer: indemma-reviewer-a3ae2d44
- model: opus
- day: 2026-12-27
- sha: 2d566aa76cb0
- verdict: land
- check: test_hand_face_lines.py, exact_hand_smoke
- remaining: after the bake: sheer south face, no living trees in 111657, pictures
- source: side-session notes: review-1342-941-813.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1

## Independent review 2026-12-28 · 98fd3333d699 · indemma-reviewer-ac171a76

- reviewer: indemma-reviewer-ac171a76
- model: opus
- day: 2026-12-28
- sha: 98fd3333d699
- verdict: land
- check: test_hand_face_lines.py, exact_hand_smoke
- remaining: Pictures after the next bake
- source: review-941-pen-land.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1

## After the bake

Built at 98fd3333d6. Only the bake shows the slab, the cliff and the cleared valley. Look at: `#view slabS:111518:eyes:180`, `#view slab0:111518:orbit:0:0.6:35`, `#view slab180:111518:orbit:180:0.6:35`, `#view valleyN:111657:eyes:0`, `#view valley0:111657:orbit:0:0.6:35`, `#view valley659:111659:orbit:0:0.6:35`. Check: a rugged slab juts over a clear drop, seen from its south edge and from the valley below, with burned trunks and no trees in the valley.

## Independent review 2026-12-28 · 30a16fe59c72 · indemma-reviewer-ac171a76

- reviewer: indemma-reviewer-ac171a76
- model: opus
- day: 2026-12-28
- sha: 30a16fe59c72
- verdict: land
- check: test_hand_face_lines.py, exact_hand_smoke
- remaining: Pictures after the next bake
- source: review-941-pen-land.md
- recorded_by: 6403b04e-c62a-49a2-ae8c-4093629084d1

## Pictures after the bake, 2026-12-28

Shape good: the slab juts over a clear drop above the charred valley. Not good: it is one flat grey-green with no rock texture, unlike all rock round it (the pack's rock_ledge). Needs the surrounding rock's material. slabS, slab0, valleyN, valley0. arch storage/rented/results/main-1228-083721-3955778 (main deb2541994)

## Note 2026-12-28

Slab texture fixed on fix/slab-and-stairdoor-1228 @ b9995f74a5: the model says land_rock and is drawn in the land's rock. Before/after pictures of 111518 and 111657 on the rented machine (arch storage/rented/results/fix-slab-and-stairdoor-1228-1228-111205-2089103): good, it matches the hillside. gate PASSED b9995f74a5 (fix-slab-and-stairdoor-1228-1228-114653-2602470); handed over for the 13:00 bake 12-28.

## Note 2026-12-28

In bake nb5-1228. Pictures already judged good on the branch (see the note before). LEFT: the user's look. Not free work: it is fixed, do not start it again. (note from the session 'Mapedit tickets from Cloudflare', which the user archives today; no session follows this up)

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
