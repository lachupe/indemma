---
id: "FIX.128"
kind: "fix"
status: "done"
priority: "P2"
area: "assets"
legacy_id: "FIX.128"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6041-6044"
closed: "2026-12-12"
---

# FIX.128 The Meshy bodies lie, die and sit 3-7 cm off the floor and hold two-handed and bow grips wider than KayKit's

## Current triage

Meshy floor/grip retargeting mismatch outstanding; current library expectations need restoration.

Evidence: ["TODO.md:6041 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6041–6044

- **FIX.128 The Meshy bodies lie, die and sit 3-7 cm off the floor and hold two-handed and bow grips wider than KayKit's**
  (found 2026-10-10 when Standout 7's fixtures left: animation_floor_smoke and skin_binding now check the library's own
  people, weapon_assets allows 0.3): fit RetargetedBody's hip motion / floor contact and the arm retarget to the Meshy
  rig, then move the checks back onto the Meshy player bodies. Owner: none yet.

## Handoff / resume

Updated: 2026-10-15 (night-occupants, branch night/occupants). Diagnosis only; nothing changed in the game.

Reproduced (headless; `tests/animation_support.gd` `floor_checks()` on Meshy bodies; probe kept at
`/home/db/mume/storage/night-2026-10-15/occupants-fix128-probe.gd`, output `occupants-fix128-probe.log`):
- `Man_Warrior_Male_Meshy.glb` lying (sleeping/bashed/incapacitated): trunk +0.064..0.067 of its height off the
  floor, lowest skin +0.011 (King: trunk ~0, lowest -0.011). Sitting: hips 0.111 (limit 0.1), lowest -0.049.
- `Townsfolk_Innkeeper_Male_Meshy.glb` lying passes; sitting: hips 0.147, trunk +0.112 (fails).
Per bone, measured inside `skeleton_updated` (modifiers applied), warrior lying: LeftUpperLeg +0.011,
Right/LeftShoulder +0.015, LeftUpperArm +0.017, Spine +0.064. The King lying: Hips -0.004, Chest +0.006, Spine +0.009.
Cause, as far as read: the Meshy body lies on its shoulders and a thigh with the back arched 5 cm above the floor.
`RetargetedBody.HipMotion._process_modification_with_delta()` (`src/runtime/bodies/retargeted_body.gd` ~296-357) only lifts a
lying body whose trunk-and-arms outline is below the floor (`lift = max(floor_y - lowest, 0)`); nothing lowers one that
hovers, and lowering it would not help, since the shoulders already touch. The mismatch is in the upper body: the
Meshy rig's shoulders/clavicles end up behind (below, lying) the spine after the arm retarget, which fits the record's
second half (two-handed and bow grips wider than KayKit's: the hands are carried from shoulders set wider/further back).
Sitting is the other way: the thighs sink (-0.049) while the hips sit high, so the seated hip height
(`SEAT_GIVE` clamp, lines ~339-351) does not fit the Meshy thigh thickness either.
Proposed fix (not tonight, needs eyes): fit the shoulder/clavicle rest offsets in the arm retarget to the Meshy rig
(compare `Shoulder`->`UpperArm` rest vectors Meshy vs library and correct them in the retarget's rest-difference),
then re-measure lying trunk and grips (`weapon_assets_smoke` allowance 0.3); for sitting, let the seated lift use the
thighs' outline with a Meshy-sized give. Then move `animation_floor_smoke` / `skin_binding_smoke` back onto Meshy
player bodies (`floor_checks([...Meshy paths])`).
Status then: open. Owner: night-occupants (diagnosis); unassigned for the fix.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: tests/animation_floor_smoke.gd:22 checks Quaternius people; Meshy player bodies dropped from checks
