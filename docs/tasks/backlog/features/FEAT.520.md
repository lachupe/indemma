---
id: "FEAT.520"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.520 — The fx seam and the first spell looks (client only)
## Goal and scope

Every spell moment gets a visual effect through one player, called by CombatDirector, starting with the
  cast frame and the attack and heal spells that already arrive as events.

Kind and size: FEAT. Size: medium. One worker, one branch. First visible change: gets the user's look, then a perf tour
  (Mobile) before more effects are written.

Scope:
  - `fx.play(cue, {caster, target, at, lands_at, weight, kill, level})`, a **player that listens to nothing**, called by
    CombatDirector and its helpers from `strike()` (spell blows), `release()` (finish), `on_cast()` (gather, fizzle,
    backfire), `on_affect()` (heal). Table `data/fx/effects.json` keyed by cue (`spell/fireball`, `cast/gather`,
    `cast/release`, `cast/fizzle`, `cast/backfire`, `affect/heal`), each effect with a `level` that gives a `scale`.
  - Pool for every layer node, a live-effect budget (start 6 Mobile/iGPU, 12 Forward+, 3 Compatibility), the setting
    full / reduced / off beside the flashes setting; scaling for low quality in the layer (particles x 0.3, no trail, no
    decal); warm-up recorded by the headless run (the recording tour plays every effect once; a test checks every
    effect's material kind is in `data/render/warm_kinds.json`).
  - About three shared materials (soft additive sprite, ring, beam strip); colour by vertex colour or modulate; no
    per-instance uniforms; no real lights; no trails.
  - Cast frame: gather glow **in the hands**, neutral colour for everybody, ending with the ring on its timeout;
    finish burst hung on `release()` (plays once for hit line + prompt); fizzle (flicker, grey puffs); backfire (dark
    pop at the caster's hands, flinch). `spark()` moves into the fx layer.
  - Carriers: orb (fireball, magic missile), bolt (lightning bolt), touch (burning hands, shocking grasp), per
    visual-design 3.2; one heal column on `affect heal` (one strength, also for the room's "X glows briefly as healing
    energy flows into him.").
  - Contract test: particles or effect quads made outside the fx layer fail.
  - Fix the stale comment in `combat_director.gd` ("MMapper does not report MUME's spinner yet") when touching it.

The user's words: "casting fail should have some fail effect in addition to animation"; "casting finish should
  have an extra animation itself"; "the attack spells - spell connecting caster and target. lightning bolt, fireball,
  harm, dispel evil, burning hands, shocking grasp, magic missile ... All need special animations and effects!";
  "I guess we in general follow the muted, serious style. No awfully flashy and long lasting effects, i guess. Also,
  spells have levels, so higher level spells should have more grand effects. Harm (though hard to animate), fireball
  should have a stronger effect that chill touch and magic missile. But they should be noticable in a fight"; "Casting
  glow - i like it, i guess."; "cast would glow at this hand concentrating, the glow would be up there in the hand."

Fact and owner: new: the facts.json row for "what an event looks like" (ADR 0212, with its `drawn_check`), arrives with this ticket

## Acceptance

- (rules):
  - No second listener of the combat feed exists; the fx layer never resolves names or queues blows.
  - A spell blow's carrier arrives at the impact time CombatDirector already uses; the hit reaction is never delayed.
  - The finish burst plays exactly once per cast, whatever order the hit line and the prompt arrive in.
  - The gather glow is gone when the ring ends, including the timeout case of somebody else's silent break.
  - A higher-level spell's effect is measurably larger/brighter than a lower-level one's, through one parameter.
  - With the setting at off nothing is drawn; reduced is smaller; every effect stays inside the live budget.
  - No effect uses a material kind missing from the warm-up record; the perf tour on Mobile shows no new long frames.
  - The effect never hides the figures for longer than a fraction of a second.

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.520).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: none (MMapper unchanged). Blocks FEAT.521, FEAT.523.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none yet (record only)
Implemented: nothing; ticket written from the study.
Validation: none yet
Next action: pick up when its dependencies allow.
Blockers / unverified: none
