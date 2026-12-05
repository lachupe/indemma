---
id: "FEAT.526"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.526 — The information output window
## Goal and scope

Output of information commands (track, locate life, watch-tower views, scry and similar) may go to a separate
  window instead of passing in the Log.

Kind and size: FEAT. Size: small-medium.

Scope:
  reuse the FEAT.525 panel component (tabs or a second instance); which commands are redirected is a table in data;
  placement as the user decided (review.md Q9): in the space between the Log and the stat window, about 3/4 the size
  of the standard Log window; a background window, under anything that pops up (gtell, tell, ticket creation or reply).

The user's words: "For track, locate life, may be something else i forget (watching from the watch tower) there
  might be also use of an extra window with output. thought i am not sure where to place it. It's not good to cover the
  log & transcript" / "I think the window may cover space between log and stat window and be about as big as 3/4 of
  standard log window. Anything popping up, like gtell or tell or ticket creationg or responding comes on tip. This window
  is background for high prio windows."

Fact and owner: none new; reads the row added by FEAT.520

## Acceptance

- the window never covers the Log or the transcript; redirected output is not duplicated in the Log; it
  can be closed and does not steal input; it sits between the Log and the stat window at about 3/4 of the Log's size; every pop-up window (gtell, tell, ticket
  creation/reply) is drawn above it.

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.526).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: FEAT.522 for any command output that needs MMapper to mark it; FEAT.525 for the component.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none yet (record only)
Implemented: nothing; ticket written from the study.
Validation: none yet
Next action: pick up when its dependencies allow.
Blockers / unverified: none
