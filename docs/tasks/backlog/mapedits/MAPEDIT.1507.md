---
id: "MAPEDIT.1507"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "93f903a778d37124cacba7c62f90d17d"
requested_at: "2026-12-19T23:51:14Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare spans and alignment from both approaches before proposing a gate design."
deep_check: "Revisit 11602 at the reported camera and from adjacent rooms after exit and return. The south gate reads as a coherent entrance joined to the city walls and road."
track: "House kit track"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "98eadd96-ad25-5797-8023-ee0843e66119", "House Kit", "House kit", "Tickets Verification", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "75eaca60e239 2026-12-25"
landed_work: "7b89bb9e8399"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1507 — The worst city gate ever, i guess

## Request and captured context

```json
{
  "context": {
    "current_room": "11602",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11602"
  },
  "created_at": "2026-12-19T23:51:14Z",
  "description": "The worst city gate ever, i guess",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 106306,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 5.9,
      "looking_down_degrees": 15.2,
      "position": [
        2971.17,
        13.47,
        2657.91
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "93f903a778d37124cacba7c62f90d17d",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -198
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          212,
          -198,
          0
        ]
      },
      "key": "mume:3763182",
      "map_id": "11602",
      "mmapper_cell": [
        248,
        -173,
        0
      ],
      "name": "Outside the South Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:51:16.603Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the gate, outside the city, and looks north (heading about 6°, so almost straight north with a slight turn east). It is raised and tilted down about 15°. The viewed room is 11602, "Outside the South Gate of Tharbad." The player's figure stands on the paved forecourt in front of the gate, facing it.

**What is drawn:**
- **Ground:** flat olive-green plane, with no road or texture variation except soft shadows.
- **Forecourt (near, centre):** a rectangle of grey-brown paving stones, with pale kerb strips along its left and right edges and a low stone wall on each side.
- **Gate (far side of forecourt, centre):** a stone-block gatehouse with a dark wooden door set in a recess. Above it sits a plain white plastered block that projects forward over the gate.
- **City wall:** long, ivy-covered stone walls run left and right of the gate. The right wall is taller and longer and runs off-frame. The left wall ends at a rounded tower at the far left edge.
- **Inside the walls (far):** white-plastered buildings with dark pitched roofs, a small timber-framed cottage at upper left, a blue water strip in a stone basin on the right, and a few more walls and rooftops behind.
- **Sky:** pale blue band at the top.

**What looks wrong against the request ("the worst city gate ever"):**
- The request is a complaint without specifics, so no particular fault is named. The most visible oddity is the white plastered block sitting directly on top of the gate recess. It looks like an unrelated building piece rather than part of the wall.
- The gate passage is narrow and tucked into a short wall stub, while the walls on each side continue far beyond it.

**Also seen:**
- The forecourt's kerbs are low and end abruptly at the outer edge.
- A dark shadow blob lies on the ground in front of the player, away from any object.
- The walls cast long shadows across the ground, and the left wall's shadow ends in an odd hard cut.

**Which rooms:** Only room 11602 ("Outside the South Gate of Tharbad") is captured, and it is clearly the viewed room. The gate and forecourt are its most likely subject. Confidence is high for the room, moderate for the white block over the gate being the target of the complaint. The other buildings are unlabelled and I can't tie them to any listed room.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The south gate reads as a coherent entrance joined to the city walls and road.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1507.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 66e39d4d69 seats the wicket under the gatehouse. All 39 rays cleared the open leaf and hit it closed in kit-verified-south. Recheck both approaches. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

The user likes the gatehouse and questions the door. Preserve the silhouette. Earlier kit-both-gates.log had 185 checks, 39 blocked rays shut and zero open. Inspect the wicket and its frame close up on both sides.

## South Gate follow-up, 2026-12-21

Carries forward MAPEDIT.1452 at 11602. Compare both request pictures, including the original 346.6 degree approach. Preserve the gatehouse the user likes. Check door surface, frame depth, wall returns and threshold from both sides with the wicket closed and open. Release door run kit-lift-1221 measured 39 blocked rays closed and none open. Appearance remains open.

## Note 2026-12-21

Pictures on main f8f05de054, 2026-12-21, original camera, read by the lead and by an independent reviewer. PART: a gatehouse that fits the walls. The wicket is small and plain, the forecourt ends in grass.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the gatehouse fits the wall, but in 11602-player its arch still holds only a small plain dark wicket, and the paved forecourt stops in open grass with no road beyond (also 11602-overview); this is the same as the PART review of 2026-12-21.

Look at: room 11602, the south gate wicket and its frame close up from outside and inside, and the forecourt's end

Pictures:
- <storage>/verify-queue/deepseek-1224/b19/MAPEDIT.1507/11602-player.png
- <storage>/verify-queue/deepseek-1224/b19/MAPEDIT.1507/11602-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: the gatehouse, which the user likes: keep its silhouette. Still wrong: its arch holds only a small plain dark wicket, and the paved forecourt ends in open grass with no road (11602-player, 11602-overview).

## Note 2026-12-24

Branch mapedit/refix-c-1224 @0bc5fe5862. Gate door: the gatehouse's oak leaves, iron and lintel were buried inside the 1.1 m wall; they now stand proud of the outer face as a great plank gate with iron bands and a boarded arch, and the plank wicket sits flush in it. Towers and arch unchanged. NOT DONE: the road south of the forecourt. The space:tharbad view has no room south of 11602 and 11602's south exit carries no road (11603's north exit does: paved, 3.8); drawing one needs new ground-road work and a render to seat it. Unchecked: nothing run or rendered, including tests/way_object_smoke.gd; wicket swing through the wall with it open. A picture (11602-player) must show the arch filled by the oak gate, the same silhouette; the road complaint will still show.

## Note 2026-12-24

2026-12-24, mapedit/1507-road-1224 @ 4aac8f0a53 (on mapedit/refix-c-1224): the frame land now carries the road of the room beyond from 11602's south side to the land's edge (InstanceSurround.way_roads(), palette_opaque.gdshaderinc FRAME_SOIL way_road()). General rule: applies to all 36 way outs whose far room has a road, Fornost's (3985 east, dirt) among them; gate silhouette untouched. UNRUN: Godot, script/shader compile, tests, gate, bake, screenshots (held by the user). Compatibility renderer shows no road. To check: south from 11602, flagstone road off the cobbled forecourt; Fornost and other way outs for dirt/trail strips.

## Note 2026-12-24

The user to the verification session, 2026-12-24, on the road question: "Also House kit, tharbad is under construction". House kit decides. Work so far, unrun: mapedit/refix-c-1224 @ 0bc5fe5862 (great gate in the arch; same branch holds the MAPEDIT.1291 arrow) and mapedit/1507-road-1224 @ 4aac8f0a53 (road out across the frame land, a general rule that shows at 36 ways out).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
