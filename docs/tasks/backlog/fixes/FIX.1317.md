---
id: "FIX.1317"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "tests/finger_curl_smoke.gd: every body with finger bones within 12 degrees of the library's finger bends in its hand; animation lab captures show fists in Idle, Walk and Punch_Cross"}
topic_plan: "self"
fast_check: "tests/finger_curl_smoke.gd --model=<a Tripo body>"
deep_check: "tests/finger_curl_smoke.gd over every body; animation lab captures on the test machine"
implementers: ["754a4724-25dd-4a82-a797-f9d1e4c29da5", "Player bodies: fingers stay open in game clips", "Tripo finger curl"]
landed: "be6f62fd3a4e 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1317 — Tripo bodies' fingers sweep sideways instead of curling in the library's clips: hand roll not matched at rest
## Goal and scope

Request: the independent review held FEAT.661 on "closed fingers in the idle": the Tripo player bodies' hands look open
in Idle and Walk, even in Punch_Cross (2026-12-20). A Blender rest-pose trial (closing and curling the rest fingers) made
no visible difference, so the cause was looked for in the client's retarget.
Outcome: the library's finger curl reaches every body with finger bones as a curl toward the palm. Exclusions: the
bodies' models and the library's clips are unchanged.
Depends on: none (unblocks FEAT.661 ticket-2 "closed fingers in the idle").
Constraints: RetargetModifier3D in local mode hands each bone its turn from rest in the parent's model-space frame
(Godot 4.7.2, retarget_modifier_3d.cpp cache_bone_rests/_retarget_pose), so a bend only carries over when the body's
rest frame points the way the library's does.

Fact and owner: new: figure.rest_match, owner src/runtime/bodies/retargeted_body.gd:match_rest.

## Acceptance

- Tripo bodies (Mixamo rig v3.0 with fingers, and the unreal-spec rig) curl their fingers toward the palm in Idle, Walk
  and Punch_Cross as the library's do: animation-lab captures of Man_Thief_Male_Tripo show closed fists.
- Bodies without finger bones (Quaternius Farmer, Meshy, Modular) are unchanged.

## Validation

- tests/finger_curl_smoke.gd (map tier): every installed body the library animates with finger bones; each finger and
  thumb segment points in its hand's frame within 12 degrees of the library's in Idle, Walk and Punch_Cross. Red on
  origin/main (Man_Thief_Male_Tripo: LeftMiddleProximal 96 degrees off in Idle), green on the branch (0.0 degrees).
- Animation-lab captures on the test machine: `<storage>/topics/bodies-1219/fanlab/fix/{Man_Thief_Male_Tripo,Farmer}/{Idle,Walk,Punch_Cross}`;
  before: `<storage>/topics/bodies-1219/fanlab/before`.

## Decisions and evidence

Measured (probe in `<storage>/topics/bodies-1219/fingers/finger_probe.gd`, clip_curl.gd):
- The UAL library holds every finger joint at 77-78 degrees about its local X (a fist) through Idle, Walk and
  Punch_Cross; its rest fingers are straight with palms down (palm normal +Y).
- The Tripo body (pb01, Man_Thief_Male_Tripo) rests with palms facing forward (palm normal -Z): its hands are rolled 90
  degrees from the library's, which match_rest() never corrected (it turned only the arm and leg lines).
- The retarget then gave each finger the same 77 degrees, but about the library's model-space axis: on the rolled hand
  that sweeps the fingers sideways in the palm's plane (toward-palm share 0.15, sideways 0.78-0.99) instead of curling
  them; the palms also faced up in Idle. That is the "open hands".
- Why the Blender rest trial changed nothing: the curl added to the rest was within the same wrong frame; the sideways
  sweep of 77 degrees per joint dominated whatever the rest held.
Fix: match_rest() also turns each hand's rest so its line along the hand and its knuckle row match the library's
(match_hand), then lines up each finger and thumb segment (match_line), which also closes the fanned rest fingers. After
it the Tripo hand's rest frame equals the library's and each finger curls toward the palm (share -0.98, as the
library's). Reaches every Tripo body with finger bones (72 player bodies and the Tripo mobs with fingers); bodies without
finger bones skip it.

## Handoff / resume

Updated: 2026-12-20 Europe
Commit: see branch fix/tripo-finger-curl-1220
Implemented: hand roll and finger lines matched at rest in match_rest(); rule test; facts row figure.rest_match.
Validation: see Validation.
Next action: coordinator lands; FEAT.661 review re-checks "closed fingers in the idle".
Blockers / unverified: weapon grips were not captured (they read the hand frame from the rest knuckles, so they follow).

## Open after landing 2026-12-20

Weapons in hand not captured after the change: weapon_props.gd reads the hand frame from the rest knuckles, so grips should follow the turned hands; check with one animation-lab capture of a Tripo body wielding a sword once the testing hold lifts.

## Left open by the review 2026-12-22

The finger curl is good in the captures and the smoke. Missing: the one capture this record asks for, a Tripo body holding a sword; no weapon smoke uses such a body. (Orga reviewer subsession; <storage>/orga-audit-1221/review-30.md)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
