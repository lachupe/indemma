---
id: "FEAT.537"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.537 — Spellcasting with Kevin Iglesias's casting set and Mesh2Motion self and area releases
## Goal and scope

Casters use Kevin Iglesias's spellcasting set: `CastingEnter01` -> `CastingIdle01` -> release `MagicAttackDirect2H01 - Cast`
(target) or `MagicAttackOmni01 - Cast` (area) -> `CastingExit01`, broken `CastingDamage01`; self releases Mesh2Motion
`Power Up`, touch and area `Two-hand Blast`. `MagicAttackCall1H01_L` only for spells called from the sky (call
lightning, harm, dispel evil, control weather); Kevin's one-handed `MagicAttackDirect1H01_L/R` never as a target cast
(chest 81 degrees side-on). Replaces FEAT.527's UAL Spell_Double rows; the anchor stays the clip row's.

Fact and owner: the figure's facing while casting and the cast anchor: the pose/clip library (as FEAT.527 leaves it)

## Acceptance

- Hip and chest yaw within 5 degrees of the idle's stance through every cast clip, M and F takes.
- The anchor named per clip row; FxPlayer only reads it.

## Validation

FEAT.527's yaw smoke extended to the new rows; quick_gate; close pictures of a target, self and area cast.

## Decisions and evidence

Decided by Fable while the user was away, 2026-12-06 (mume3d-knowledge readings/animation-clips-2026-12-06/decisions-fable.md, section 2); measurements in stance.md beside it.
Waits on: FEAT.99 (the animation library wired in), FEAT.527 landed and looked at, and the user's word that Kevin's
non-redistributable files may ship baked inside the game (Fable did not decide this).
The user, 2026-12-06, asked "may Kevin's animation files, which can't be redistributed, ship baked inside the game?":
"Yes". This confirms ADR 0198 (Kevin Iglesias clips are closed: kept in indemma-closed, they reach players only inside
the built packs); no new ADR.

## Handoff / resume

Updated: 2026-12-06 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for FEAT.99 (the animation library wired in) and FEAT.527's look; then build
Blockers / unverified: FEAT.99; FEAT.527 landed and looked at

## Dependency taken from this record's own text, whole ticket (2026-12-25)

Depends on: FEAT.99
