---
id: "FEAT.521"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.521 — The rest of the spell effects that already arrive (client only)
## Goal and scope

Finish everything that today's events can drive, on the FEAT.520 seam.

Kind and size: FEAT. Size: medium. May be two branches: (a) attack carriers, (b) quake and shells.

Scope:
  (a) harm (dark column), dispel evil (beam), colour spray, chill touch, smother, black breath, call
  lightning's ground ring and scorch, kill variants for all attack spells; (b) earthquake dust, floor wave and indoor
  ceiling debris on "Some debris falls on you from above." (a `blow` with no actor already arriving), sanctuary shell
  through **BodyMarks** (a new state, never a second writer of the overlay, `next_pass` with a vertex grow), then armour
  and shield; the icy-ring-style flashes wait for FEAT.522. Shell budget: player, target, then nearest.

The user's words: "Earthquake, debris indoors"-class asks in BRIEF.md; "Harm (though hard to animate), fireball
  should have a stronger effect that chill touch and magic missile. But they should be noticable in a fight"; "No
  awfully flashy and long lasting effects".

Fact and owner: none new; reads the row added by FEAT.520

## Acceptance

- every one of the 15 `CombatDirector.SPELLS` has a mapped cue or is listed as deliberately undrawn;
  the overlay has a single writer; effects scale with level; shells obey the budget; no thunder-delay (no sound).

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.521).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: FEAT.520.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none yet (record only)
Implemented: nothing; ticket written from the study.
Validation: none yet
Next action: pick up when its dependencies allow.
Blockers / unverified: none
