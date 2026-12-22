---
id: "FIX.492"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FIX.492 — Secret exits behind rock heaps don't hide: 15257 Redhorn Pass north (looserocks) shows the room behind low boulders and a black square opening; heaps must hide, the way in a narrow crevice
## Goal and scope

The user, 2026-11-13 ~22:20, at 15257 The Redhorn Pass, north exit "looserocks" (secret; Drawn "heap north: loose fallen rocks rock"): "This is a reeeeally lousy secret exit covering. You can see the room behind the rocks! Make boulders higher and bigger. Possibly raise the northern room a bit. Fix the black square 'entrance'. Make the boulders higher, more massive and the entrance like a small crevice between them. If needed, use one of the crevice cave entrances."

Seen: a ring of low pale boulders (knee to hip high) with a flat grey block and a black square opening in their middle; the room north shows over them.

## Acceptance

- Class: a secret/hidden exit covered by a heap (looserocks, rubble, boulders, fallen rocks) draws a heap that hides: taller than a character's eye line, massive boulders closing the side, the room behind not visible from the room in front at play camera heights.
- The way through is a narrow dark crevice between boulders (reuse a crevice cave-mouth piece we have), never a black square or a flat grey block.
- 15257: may raise the room north a bit (hand height) if the heap alone cannot hide it.
- Count: hidden heap exits whose heap is lower than the eye line or that show a square opening, before -> 0; a test for any map.

## Validation

quick_gate; capture of 15257 only when the user asks.

## Decisions and evidence

User screenshot 2026-11-13 evening; user mapedits in the same session about the Redhorn stair and gate ("scale down the stair and the gate by 30%"). Related: FIX.483 (way-ins from the door name and both rooms' words).

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed by the ThinkPad lead)
Implemented: nothing yet
Next action: find the heap piece and the opening kit used for hidden heap exits; set heights/sizes as a rule; crevice mouth
Blockers / unverified: none

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1809.json):

> The boulders to the north are still like 0.5m high as seen from the southern room. And the exit ios still black square

## Triage 2026-11-30

Verdict b (duplicate or same topic): FIX.512's Linked line names FIX.492 (15257 north) from the 2026-11-14 18:09 acceptance; the heap-hides rule (6452ab28e, c368f6985) was judged broken after it (boulders still ~0.5 m, black square) and FIX.512 carries the doors/exits class. Superseded by FIX.512. Table: docs/tasks/triage-stale-1130.md.
