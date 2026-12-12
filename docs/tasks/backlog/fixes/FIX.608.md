---
id: "FIX.608"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/reds-a@2bcd7fbde"
stage_note: "verified by shots 2026-11-25: the saddle finder fix is a rule-tested code fix (rider_combat_smoke); no room look"
verified_before: "2026-12-02"
---

# FIX.608 — Riders on the Tripo steeds sit on the withers: the saddle finder took the rig's Chest bone (rider_combat_smoke red)
## Goal and scope

A rider on any of the Tripo steeds (Rohirrim, Chestnut, Sable, Barded destrier, Sturdy pack steed) sat on the
withers, 0.21-0.45 m ahead of the body's middle: BodySaddle.find_saddle() looked for the bone names Torso, Back, Body,
Chest, Spine, Hips in that order, and on the Tripo rigs (no Torso/Back/Body) the first hit was "Chest", the front of the
trunk. The fight stance stands the mount by saddle_offset(), so the one fought ended 1.46 m from the saddle at bearing
-1.40 (not SADDLE_REACH 1.3 at -MOUNT_BEARING), and the mount's surge was capped away. The landing 9113acf2a (mobs-e,
2026-11-21) put the Tripo steeds into the common horse pool ("steed" in creature_catalogue.json), so "a trained horse" of
tests/rider_combat_smoke.gd got the Rohirrim steed and the test went red. Owned: `src/runtime/bodies/body_saddle.gd`.

## Acceptance

- The saddle of a rig without a named trunk (Torso, Back, Body) is over the back bone nearest the middle of the body's
  length (trunk_bones(): bones resting above half the body's height), never a bone picked for being called Chest.
- Quaternius animals are unchanged (Torso, offset z -0.137); Tripo steeds now -0.09..+0.08 (were +0.21..+0.45).

## Validation

`tests/run_all.sh rider_combat_smoke --no-cache` on arch: green (stance 1.30 at -1.07; two riders 1.66, -1.07/-1.13). `tools/quick_gate.sh` on fix/reds-a before hand-over.

## Decisions and evidence

Bone positions probed on arch for the six horse bodies (Quaternius Torso -0.24; Tripo Chest +0.19..+0.39, Spine/Spine2
-0.09..+0.08). The test was right; the code is fixed, not the test.

## Handoff / resume

Updated: 2026-11-22 (Europe/Berlin)
Commit: fix/reds-a
Implemented: see Goal and scope.
Validation: see Validation.
Next action: coordinator lands fix/reds-a
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: src/runtime/bodies/body_saddle.gd trunk_bones() landed; stage user, shots verified 2026-11-25.
