---
id: "FEAT.64"
kind: "feature"
status: "done"
priority: "P2"
area: "animation"
legacy_id: "FEAT.30 (dressing branch, 2026-10-14; renumbered 64 on landing)"
owner: "unassigned"
source: "User request in conversation, 2026-10-14"
closed: "2026-10-25"
---

# FEAT.64 — Full Universal Animation Library: install the paid tier and wire its weapon clips
## Goal and scope

The user, 2026-10-14: add support for the full Universal Animation Library. Today we have the free
Standard files (`UAL1_Standard.glb`, `UAL2_Standard.glb`, replaced by Pro on 2026-10-24, about 70% of UAL2); `docs/weapons.md` lists the
gaps: no spear or polearm thrust or sweep, the bow from KayKit's chibi clips, no axe swing, no draw or
sheathe, no kick.

- Buy (the user) and install the paid tiers outside git, by an install script like the other packs
  (`docs/packs-wanted.md`, `docs/setup.md`); record provenance (CC0).
- Map the new clips in `EntityView.ACTION_CLIPS` / `STRIKES` / `HEFT` by weapon kind (spear and polearm
  thrust, bow draw/release, combos, directional dodge) and check them on the bodies as the weapon-hand
  tests do (`tests/animation_smoke.gd`, `tests/grip_hold_smoke.gd`).
- Use the Source `.blend` (the rig and every clip) for authoring our own clips on the exact rig and for
  checking bodies against it in Blender.

Not a weapon bone: the UAL rig has none (65 bones, fingers, no socket); weapons stay on the hand bone
with our grip transform. Finger bones for our bodies: see the section below.

- 2026-10-23: the animation library (FEAT.98) lists which of its gaps the paid tier would fill (dual wield,
  polearm, bow, kick, draw/sheathe with fingers); the choice between it and Meshy is FEAT.101.

- 2026-10-24: the user bought UAL1 Pro and UAL2 (Source) and agreed to make Pro the game's base library: installed as
  `assets/animations/quaternius/UAL1.glb` (119 clips + A_TPose) and `UAL2.glb` (133); every Standard clip name
  is kept (Pro is a superset, same 65-bone rig), so nothing is mapped. Wiring is still open. Clips FEAT.64 wanted
  that Pro has: **bow** Bow_Notch, Bow_Aim_Up/Neutral/Down, Bow_Shoot, Bow_RapidShoot_Loop; **kick/knee/punch**
  Kick, Melee_Knee, Melee_Knee_Rec, Melee_Uppercut, Melee_Combo, PunchKick_Enter/Exit; **draw/sheathe** (sword)
  Sword_Enter, Sword_Exit; **sword family** Sword_Light_A-D (+_Rec, Light_Combo), Sword_Heavy_A-D (+_Rec),
  Sword_Attack_Standing, Sword_UpperCut, Sword_GroundPound, Sword_Aerial_*; **dodges** Dodge_Left/Right;
  **hits** Hit_Shoulder_L/R, Hit_Stomach; **shield** Shield_Dash, Shield_OneShot, Idle_Shield_Loop/Break; also counter/shop, crouch, crawl, climb, fish, mining, bandage clips.
  **Not in Pro:** spear/polearm thrust or sweep, dual-wield, crossbow, a bow draw-to-sheathe, an axe swing
  (searched all 253 names for Spear, Pole, Dual, Dagger, Axe, Crossbow, Sheath, Draw). Those stay with Kevin's
  polearm/dual sets or text-to-motion (FEAT.101). Pro's draw/sheathe is Sword_Enter/Exit only.

## Acceptance

- The paid clips load for every library body; each weapon kind plays a clip that fits it (a spear
  thrusts, a bow draws), right hand striking per `weapon_hand_checks()`.
- Two-handers keep the grip in the new clips (`GripReach`, `grip_hold_smoke`).
- The pack is not committed; a fresh machine installs it by script.

## Validation

`animation_smoke`, `grip_hold_smoke`, `weapon_lineup` off-screen only if the user asks; quick gate.

## Decisions and evidence

- **Decision 2026-10-25, the user: "It done".** Closed done. Checks the record names: the pack is installed
  (`assets/animations/quaternius/UAL1.glb` and `UAL2.glb`, 2026-10-24); `tests/animation_smoke.gd` and `tests/grip_hold_smoke.gd`
  exist (not run for this closing). The record's "wiring is still open" note moves to FEAT.99 (wire the animation library into the game), which stays open; the
  clips Pro does not have (spear/polearm, dual wield, crossbow, axe) are FEAT.101.

- Needs the user's purchase. UAL2 Source: $14.99 or more on itch.io (or a Patreon tier); UAL1 Pro
  (120+ clips against our 43): price not confirmed. Before buying, check the paid-only clip list in
  Quaternius's animation viewer (https://quaternius.com/animviewer.html): that spear, bow and dodge are
  paid-only comes from a third-party repo, not verified.

## Finger bones: our bodies on the UAL skeleton (added 2026-10-14, the user's yes)

Fingers help only bodies that have finger bones; ours (Standout 7, Tripo, Meshy) have none. Fit the UAL
skeleton (five fingers per hand) to a generated body in Blender and bind it with automatic weights, so
the body runs on the exact rig the clips were made for: nothing lost in the retarget, the clips' finger
motion comes through. The Source `.blend` makes it easier; the installed Standard GLBs would do.

- Needs hands with separated fingers (FEAT.63's Mesh Edit when they come fused).
- A fist when holding a weapon: clips do not always curl the fingers, so at run time a skeleton modifier
  bends the finger bones to a fixed grip around the weapon (beside `WeaponProps.GripReach`).
- Alternatives if our own binding is poor: Mixamo's free auto-rigger (fingers; Mixamo names already map
  to UAL; manual upload, for a few hero bodies), Reallusion AccuRIG (free; licence to check), Auto-Rig
  Pro (paid Blender add-on).
- First trial: one body with clean hands, rigged, fist pose added, checked in the weapon lineup
  (off-screen only if the user asks) and by `retarget_check`.

## Handoff / resume

Updated: 2026-10-14
Commit: branch `claude/feat-dressing-task` (this record only)
Implemented: nothing
Validation: none
Next action: the user checks the viewer and buys
Blockers / unverified: the purchase; the paid-only clip list
Proposed TODO / changelog text: none until built
