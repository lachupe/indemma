---
id: "FEAT.527"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-05 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: measure the cast clips' yaw and choose clip or retarget
Blockers / unverified: none
