---
id: "MAPEDIT.1293"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e67c192ba37bcd168316a0d521e50d8a"
requested_at: "2026-11-28T11:13:49Z"
stage: "shots"
branch: "mapedit/troll-caves-1129@f8cf87f2d"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1293 — the up exit has a ladder, this ladder is like totally outside of the room now. I guessthe attempt wa

## Request and captured context

```json
{
  "context": {
    "current_room": "119147",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119147"
  },
  "created_at": "2026-11-28T11:13:49Z",
  "description": "the up exit has a ladder, this ladder is like totally outside of the room now. I guessthe attempt was to place it diagonaly, leading towards the next room. But the caves never opened up to accept this movement. May be this is one of the cases where the cave storey to storey connection could be applied",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 15600,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 311.5,
      "looking_down_degrees": 49.2,
      "position": [
        5642.6,
        4.12,
        1568.03
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "e67c192ba37bcd168316a0d521e50d8a",
  "rooms": [
    {
      "authored": {
        "centre": [
          378,
          -132
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -4
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          378,
          -132,
          -4
        ]
      },
      "key": "mume:6168110",
      "map_id": "119147",
      "mmapper_cell": [
        378,
        -133,
        0
      ],
      "name": "Subterranean River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:13:56.092Z"
  }
}
```

## What the picture shows

**View:** The camera is at about (5642.6, 4.12, 1568.0), looking northwest (heading 311.5°) and tilted down about 49°, with a 40° field of view. It is low, a few units above the floor. The viewed room is 119147, Subterranean River (mmapper cell 378, -133, 0), and the view centres on it. The whole picture is very dark.

**What is drawn:**
- **Ground:** Dark brown, rough, rocky floor fills the lower half and the right side. A narrow, lighter olive-green strip runs diagonally along the bottom-left edge, possibly a raised ledge or the edge of a slab.
- **Water or pool:** A large, dim olive-green basin sits in the centre-right, with a circular ripple or rim shading. It looks like a pool or sunken water area.
- **Walls:** Rough dark rock walls rise on the far (northwest) side and curve over the top of the view. An orange-brown rock ledge or overhang runs across the top of the pool.
- **Left, mid-height:** A stepped, jagged dark object with small lit faces. It could be a ladder, stairs or a rock pile. I cannot confirm which, and it is the only candidate I can see for the ladder.
- **Right edge:** A thin orange-brown upright slab stands near the pool's right side.
- **Edges:** Jagged dark silhouettes along the top-right and bottom-right are probably unlit rock or geometry edges.
- **Labels:** None visible.

**What looks wrong against the request:**
- The request says the ladder hangs outside the room. In the picture, the stepped object on the left appears to stand off the rock floor and past the ground's edge, which fits the report. It is hard to be sure in this light.
- The request says the diagonal up connection never opened the cave. I cannot see any opening in the walls that would take a diagonal exit.

**Also seen:** The lighting is so dark that most surfaces are hard to read. The ground's edge at the bottom-left looks like a separate slab.

**Likely target:** Room 119147, Subterranean River (map id 119147), is the viewed room and the most likely subject. I am fairly confident about the room, but only moderately confident the stepped object is the ladder, since the image is too dark to confirm it.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/troll-caves-1129, spec tools/place_by_hand/mapedit_1129_troll_caves.json (one spec for the batch; not applied to layout_hand.json on the branch: its lines take over 2026-11-24 lines of abr-troll-caverns, so the integrator applies it with --force). No bake: shows after the coordinator's landing bake. Done. The way up is now a storey-to-storey link: Watery Descent 119145 from (377,-133), diagonal, to (378,-132), straight over Subterranean River 119147; Shattered Forge 119144 moved with it to (378,-133) to stay its south neighbour. Undo: drop the line(s) from the spec and apply again. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/troll-caves-1129@f8cf87f2d, spec tools/place_by_hand/mapedit_1129_troll_caves.json, applied by the integrator with --force (takes 2026-11-24 abr-troll-caverns lines); space_dump --all over the spec's lines --against the base moves only the 11 batch rooms (0 stale, 0 warnings, no clash); tests/test_specs_apply.py and tests/test_hand_layers.py OK; waits for the coordinator's landing bake.
Track: FEAT.272 (ways up and down, 2026-11-29)
