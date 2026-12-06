# 0268 — A spell's impact is drawn on the one struck at its answer; harm and dispel evil centre there
Status: accepted
Date: 2026-12-05   Decided by: the user (impact first); FEAT.521 (how)
Tags: combat, rendering, effects   Tickets: FEAT.520, FEAT.521

## The user's words
> What is missing is impact animation. Some spells like harm  dispel evil are concentrated around the impact more then effects, i think

(indemma-knowledge readings/spell-effects-2026-12-05/review.md, "FEAT.520 round 3 look".)

## Decision
- Every attack spell has an impact on the one struck at the moment CombatBlows answers the blow (the one owner of when
  the struck figure reacts). Where that answer moves (a death line flushes the blows waiting on the dead), the effect
  lands with it: the answer itself calls `FxPlayer.land()`, and a death calls `FxPlayer.slain()`, which also turns the
  effect into its kill variant. No second clock for impacts exists.
- Harm and dispel evil are drawn impact first: they gather and burst round the one struck; nothing travels but, for
  dispel evil, a faint short light from the caster's hands.
- A lasting protection seen on the body (sanctuary, armour, shield) is a shell drawn by BodyMarks, the one writer of
  the layer over the body: the shell is the overlay's next pass (a vertex grow), faded in and out in a few steps of
  shared materials. Only so many figures wear one (the budget per renderer): the player, the target, then the nearest.

## Why
The user's words above; principle 1 (one owner of a fact: the answer's time, the body's overlay).

## Consequences
New spell looks name what they draw before, at and after the answer (FxShow.LEAD, AFTER, KILL_AFTER). The facts row
`body.overlay` forbids a `material_overlay` written outside BodyMarks (and the pristine restore of RigPool, and the
rooms' ice).

## Sources
FEAT.521; ADR 0264.
