---
id: "FIX.1964"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1542"]
owner: "unassigned"
request_id: "93ed7dcc56b684fcb4857097427fdb10"
requested_at: "2026-12-26T21:39:42Z"
verification: {"scenario": "The reported north door is drawn right in the room"}
topic_plan: "self"
fast_check: "rented smoke"
deep_check: "quick_gate --landing"
landed: "8ad2b77709a3 2026-12-30"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "740882d6-588e-4702-9566-9050322204ac", "Bugfixing", "Hardening", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "doors session", "hardening-swarm"]
user_word: {"quote": "1 (Close the 3 already-landed P1s FIX.1964, FIX.1434, FIX.2502)", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.1964 — door flickers

## Request and captured context

```json
{
  "context": {
    "current_room": "123232",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123232"
  },
  "created_at": "2026-12-26T21:39:42Z",
  "description": "door flickers",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 154696,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1232,
        15.79,
        222.65
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "93ed7dcc56b684fcb4857097427fdb10",
  "rooms": [
    {
      "authored": {
        "centre": [
          103,
          -49
        ],
        "frame": "space:cosy-inn",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-tower-hills",
        "position": [
          103,
          -48,
          0
        ]
      },
      "key": "mume:4831075",
      "map_id": "123232",
      "mmapper_cell": [
        103,
        -49,
        0
      ],
      "name": "Cosy Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:39:49.685Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the Cosy Room (id 123232, the current and viewed room), looking north (heading 0). It is raised about 15.8 units and tilted down about 46 degrees, so the floor fills the lower two-thirds of the picture and the north wall rises at the top.

**What is drawn:**
- **Floor:** Cobblestone in warm brown and orange tones, lit by the lantern glow. The player figure stands near the centre with a teal selection ring under it.
- **North wall (far side, centre):** A tall arched wooden door, dark oak with orange-red carved or glowing patterns. It is closed. Its label in the target panel reads "Door: n · door".
- **North wall (flanking the door):** Whitewashed panels framed by dark oak timbers, with large multi-pane windows on either side.
- **Upper area:** Dark roof beams and rafters across the top edge.
- **East and west sides (left and right of the view):** Whitewashed walls with timber framing, running toward the camera.
- **Props:** A small object labelled "Lantern" lies on the floor near the bottom centre, in front of the player.
- **Labels:** "Lantern" is the only in-world label visible.

**What looks wrong against the request ("door flickers"):**
- The north door's orange-red glow and carved surface appear to be the spot where flickering would show. A single still frame cannot confirm motion. This is a guess: the door's lighting or texture may be unstable.
- The room description says a single lantern hangs from the rafters, but the lantern in the picture sits on the floor and the transcript says it was set on the ground. This is a mismatch but unrelated to the door.

**Also seen:** Nothing else clearly broken. No gaps, floating pieces, or stray exit arrows are visible.

**Likely target:** The north door of Cosy Room (id 123232), which is the only exit. I am fairly sure (about 75%) the request points at this door, since it is the only door in the picture and it is the one the transcript mentions. The flicker itself is not visible in the still image.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- At Cosy Room (map id 123232) the north door does not flicker: no two surfaces of the door and its doorway lie in one plane.
- A rule test guards the rule.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1542.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Not reproduced (2026-12-27)

Not fixed. Renders on the rented machine of main 7f21d64c93 at the request camera, at noon and at hour 3, Forward+ and Mobile: the north door is one closed leaf with planks and iron bands, clean. The Compatibility run fell back to llvmpipe and was thrown away. Probe of everything within 1.5 m: one leaf (door-leaf, z 200.40..200.65), HouseFrame and HousePanels; no second leaf. The request picture does show the fault: irregular dark shapes over the orange leaf and no planks or bands, like a second surface or something behind showing through (guess: the visitor the tutorial puts behind the door). Not checked: the player's own renderer and release, and a live tutorial session with the visitor in the next room. Next: ask the user for the renderer in Settings and whether it still happens, or replay that tutorial step.

## Independent review 2026-12-27 · e6980df74617 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: e6980df74617
- verdict: hold
- check: door_leaf_kits_smoke
- remaining: shots of 123232 north at bias 0.1 and 0.3 with FIX.1987 and without LEAF_LOD_BIAS
- source: storage/topics/bugfixing-1224b/review-independent-50.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-27: FIX.1987 does not cure the torn leaf. 123232 north at bias 0.1 and below: without it a slanted shard, with it three planks and gaps (storage/topics/bugfixing-1224b/seen-1964/with-and-without-1987.png); whole at 0.3. The coarse level loses whole planks. Cure now sought in FarLevels.clustered() for every model, fix/1964-far-parts-1227; LEAF_LOD_BIAS only if that leaves a reason.

## Not cured yet

The far-parts fault found on the way is FIX.2038. The flicker of the door at 123232 is not shown cured: its far level needs 104 units, the camera reaches 71.

## Decisions and evidence

28 Dec: measured on the door of 123232 over ten small camera steps. The jittering dark dashes are hairline cracks between the planks (separate boxes, 0.03 to 0.8 pixel wide), not a texture fault and not two surfaces fighting. Closing the cracks removes only 8 % of the changing pixels under the default smoothing; the rest are ordinary edges. MSAA 4x halves them (447 to 199) and draws the cracks as steady faint lines; the game offers no MSAA today. So the cure is a graphics setting: the user's choice. Notes: storage/topics/bugfixing-1224b/1964-findings.md, 1964-crack-frames.png.

## Question for the user (answered 2026-12-29)

The user, 2026-12-29: "What is this edge smoothening option? If easy to add, ok". Built as the Anti-aliasing choice MSAA 4x, off by default.

- Add an MSAA choice to the graphics settings (off by default, measured cost first), or accept the faint shimmer?

## Note 2026-12-29

The user, 2026-12-29, asked whether to add an edge-smoothing option (MSAA, off by default, cost measured) or accept the faint shimmer: "What is this edge smoothening option? If easy to add, ok". It is easy: one more choice in the Anti-aliasing row that exists. So it is built; the default stays as it is.

## Note 2026-12-29

Frame cost, 2026-12-29, RTX 3060 Ti, 1920x1080, Forward+, tip cbc94e9bf5, SMAA against MSAA 4x, graphics card time per frame: 123232 3.98 -> 4.27 ms, 117089 5.01 -> 5.45 ms, 118141 10.2 -> 11.4 ms, so 7 to 12 % more. One full pair; the repeated SMAA run agreed within 0.03 ms in the first two rooms, then the second round was cut off before 118141 and before its MSAA run. Not measured on a weaker card. Results: storage/tmp/hardening/1964cost.

## Independent review 2026-12-29 · cbc94e9bf552 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: cbc94e9bf552
- verdict: land
- check: graphics_settings_smoke
- remaining: gate; a picture of water under MSAA; two small MSAA faults noted: grey single-pixel specks at the hedge of 123232, a thin light line under the storey beams at 117089
- source: storage/tmp/hardening/review-1964.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- answers: edge_trial order; the note on stutter; cost measured; the HOLD of 2026-12-27 judged another attempt (e6980df746), not in this branch
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · 1ada1afa6cc2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 1ada1afa6cc2
- verdict: land
- check: graphics_settings_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: graphics_settings_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-31

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the dark patches of the player's picture are gone, the north door is clean planks in all stills; but flicker needs movement, and in the step pairs the door does not move (default SMAA: at most 1 of 255 levels differs), so they do not test it. The ticket's record also measured remaining jitter at the default setting
Missing view: room 123232, the player's camera toward the north door: 6 or more frames in a row of a real slow camera move (the door shifts by some pixels), door cropped large, once with the default anti-aliasing and once with MSAA 4x; also the Anti-aliasing list opened with MSAA 4x in it
Capture plan: 84b73bed0345cda45a736552885ef13859b3ce95b087e703f6f64271299a00da

## Verification 2026-12-31: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: at the default setting the door still flickers in small

Look at: room 123232, the north door in the same slow move at the default setting, plank lines and bands steady from frame to frame

Pictures:
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/123232-player.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/123232-overview.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-msaa-0.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-msaa-1.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-msaa-2.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-msaa-3.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-msaa-4.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-msaa-5.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-msaa-6.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-msaa-7.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-smaa-0.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-smaa-1.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-smaa-2.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-smaa-3.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-smaa-4.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-smaa-5.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-smaa-6.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/move-smaa-7.png
- <storage>/topics/hardening-1230/verify/batch3/FIX.1964/settings-msaa.png

## Decision 2026-12-31

The user, 2026-12-31: "Msas atays an option. Can we improve the flickering in other way?" So MSAA 4x stays a choice and the default stays Auto (SMAA). The other way: the plank doors (assets/house_parts/door-leaf*, tools/blender/house_parts.py door_leaf()) have slits of 3 to 5 mm right through between the boards; they show as dark dashes that come and go with the camera. Close them in the model.

## Calmer without MSAA 2026-12-31

Branch fix/1964-plank-slits-1231 @ aba9da3d1d: the grooves of Bree's door leaf are painted in its wood picture instead of cut, and the see-through slits of the house kit's plank leaves are closed. Door pixels that jump away and back in the same eight-step move at 123232: SMAA 138 to 18, MSAA 25 to 7. Gate passed, no bake, reviewed LAND (storage/topics/hardening-1230/review-1964.md). Waits for the user's yes before the hand-over.

## Decision 2026-12-31, painted grooves

The user chose the painted grooves over cut ones (wider grooves, or a second near model) and said: Land.

## Closed by the user, 2027-01-01

> 1 (Close the 3 already-landed P1s FIX.1964, FIX.1434, FIX.2502)

Source: chat 2027-01-01. Recorded by unregistered.
