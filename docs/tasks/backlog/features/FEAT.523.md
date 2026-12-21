---
id: "FEAT.523"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.523 — Travel and creation looks: portal gates, fades, mushroom, heals
## Goal and scope

Draw what FEAT.522 delivers.

Kind and size: FEAT. Size: medium; may be two tickets (travel; creation and wards and heals).

Scope:
  - **Portal gates in exits**: a tall standing glowing gate in the exit (Diablo-style, swirl shader written by us),
    **one per exit at most, several per room**; direction from the event; **first free exit** when none is named,
    corrected when a later line or look names one; far-end gate fainter; entering dissolves the figure into the swirl;
    closing shrinks it; entered with `enter portal <direction>`.
  - Arrival/departure fades for teleport, summon, transfer, recall as one look, gold for cleric spells, violet for mage
    spells; white-violet fade for the player's own recall.
  - Mushroom sprout (object layer, owned by the room view).
  - Icy ring: a small frost flash for **everyone's** ring where the events allow.
  - The four heals, **each clearly distinct** (colour, shape, height), plus cure poison/disease/blindness.
  - Entering a room mid-cast starts the gather on that figure; scroll/wand casts start from the landing line without a
    gather.
  - Sneak and hide-leave fades (BodyFade exists).

The user's words: "Unless something was changed, I think you can cast portal without specifying exit, then it
  will just appear at the first none occupied exit of just randomly. But portal stands at some exit. There can be only
  one portal at this exit. you can enter port <direction>, i.e. they may be more then one portal in the room. I imagine
  someting like diablo portals to be honest."; "We need to make it obvious which heal it was."; "Why not everyones icy
  ring shows a little effect? Would be nice."

Fact and owner: none new; reads the row added by FEAT.520

## Acceptance

- no exit ever holds two portals; a portal without a named direction occupies the first free exit and
  moves when the direction becomes known; the gate is inside the exit's doorway whatever the exit's direction; the
  four heals are pairwise distinguishable in a still picture; the muted style and level scaling hold; effects obey the
  budget and warm-up; the fall-room line "X suddenly falls twisting to the ground and, while falling, suddenly
  disappears." draws nothing (a fall room, not an effect).

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.523).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: FEAT.520 (seam), FEAT.522 (events).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none yet (record only)
Implemented: nothing; ticket written from the study.
Validation: none yet
Next action: pick up when its dependencies allow.
Blockers / unverified: none

## Refresh 2026-12-22

Ready: its dependencies FEAT.520 and FEAT.522 are done (159a7eb931, 2026-12-10).
