---
id: "FEAT.527"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "7c12e93bacec 2026-12-06"
stage: "shots"
prove_by: "cast_stance_smoke"
branch: "feat/cast-stance-527"
stage_note: "landed 2026-12-06; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.527 — Cast clips stand side-on to the target
## Goal and scope

A figure casting at a target faces it with its whole body. Today the root faces the target exactly, but the cast clips
`spell_simple_enter` and `spell_simple_shoot` twist the hips about 27 degrees and the upper chest about 44 degrees away
from their idle direction, with the left hand reaching forward, so every caster stands side-on (measured by a headless
probe in FEAT.520 round 4; pictures <storage>/fx520/pictures-r4/). The fix is in the clips or their choice (a cast clip
whose chest faces forward, or a retarget offset owned by the pose library), never a turn added in the effects layer.

The user, 2026-12-05, choosing to land FEAT.520: "Land; stance ticket".

Fact and owner: the figure's facing while casting; owner the pose/clip library (`tools/facts.py who` the clip choice
before writing).

## Acceptance

- A caster's chest and casting hand face the target during the cast clips, within a few degrees, for every body that
  uses them.
- The spell effects (FxPlayer) still start at the casting hand; no facing code is added in fx.

## Validation

A probe or smoke measuring hip and chest yaw against the target during the cast clips; quick_gate; close pictures.

## Decisions and evidence

Found during FEAT.520 (spell effects player), round 4 report on the laptop channel 2026-12-05.

## Handoff / resume

Updated: 2026-12-06 (Europe)
Commit: feat/cast-stance-527 (FEAT.527 commit)
Implemented: Fable's decision 1 (mume3d-knowledge readings/animation-clips-2026-12-06/decisions-fable.md): the UAL
Spell_Double set in the cast rows, Spell_Simple gone; release = one shoot cycle then the exit, lost concentration =
Idle_No then the exit, struck = Hit_Chest then the exit (EntityView.FOLLOWED_BY); self spells go straight to the exit
(spell aim in data/spells/spells.json); the hand anchor named by the clip row (HAND_ANCHORS, "between" for
Spell_Double), read by FxShow through EntityView.hand_anchor(); STRIKES contact of spell_double_shoot measured (0.0, 0.5).
Validation: tests/cast_stance_smoke.gd on 310 bodies: no cast clip turns more than 3.3 degrees further from the target
than the idle; fx_player_smoke, combat_smoke, head_ties_smoke, skin_binding_smoke green.
Next action: land; close pictures at acceptance (both hands' glow between the hands: if the hands stand wider than the
glow, the row's anchor becomes left, a data change).
Blockers / unverified: the Spell_Double clips stand up to 7.3 degrees squarer than the idle (the two-sided 5-degree
band of the decision fails on the squarer side; the smoke checks the side-on direction). The player's own self spell
is let go at its affect line; if Char.Vitals' waiting drops first, it still throws (no spell named yet then).
