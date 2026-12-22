---
id: "FIX.498"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-14"
---

# FIX.498 — Mobs listed under Missing (wargs, brown fox): mobs are dynamic content, never a missing look
## Goal and scope

Filed from the user's mapedit requests of 2026-11-13 (imported 2026-11-14) as one class instead of one fix per room.

Evidence: MAPEDIT.654 (3479: wargs listed Missing; 'WARGS are content of the room, dynamic content. They are not missing') and MAPEDIT.679 (104164: 'brown fox cannot be missing, its a MOB').

## Acceptance

Mobs and other dynamic content read from words (animals, people, monsters) are never listed under Missing in the room panel; they belong to the mob layer. A test over the room records: no Missing entry whose reading kind is a mob/creature.

## Validation

quick_gate; the count on a preview world.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch fix/498-mobs-not-missing (ThinkPad side session)
Cause: the room record judged every rr-6 props row against the baked props; the reader lists mobs it saw ("A grey wolf is here")
among the props, and no bake stage draws a mob, so each fell to Missing.
Fix: room_record_checks.is_mob(): a props row the reading's own life rows (mobs_seen, animals, people) name, or whose quote opens a
mob's room line in data/mobs/mobs.json, is n/a "mob: the mob layer shows it" (a baked prop quoting it still wins). A name alone
does not count (a mob named "tree"). Count on main's world: props rows Missing 4580 -> 3802; mob rows on Missing 778 -> 0.
Notes rebuilt. MAPEDIT.654 needs verification; MAPEDIT.679 partly (its north exit is not this class).
Next action: land; the user verifies the cards.
