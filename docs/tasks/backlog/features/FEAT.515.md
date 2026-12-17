---
id: "FEAT.515"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.515 — Reading facts: a drawn check (the drawn land's rises between two rooms agree with the held reading facts' orders)
## Goal and scope

The reading facts (`reading.facts` in docs/contracts/facts.json: rules `tools/terrain_facts.py:reading_facts`, one writer the facts
transformer's export `tools/transform_facts.py`, record data/world/reading_facts.json) have no drawn_check: nothing reads what is drawn
and holds it to them. Fable's review of FEAT.514 (storage bake-model/FABLE-REVIEW-S1.md, section 5) named the missing row; FEAT.514 adds
the row without a drawn_check (it runs no bake and no Godot) and this ticket adds the check.

A check that reads the drawn land (the baked floors as the game draws them, not the solve's own numbers) and holds every held reading
fact's order between its two rooms (an `order` fact: b over a, or level, as the fact says, within its sigma), rule-shaped: any correct
map satisfies it, no room list or count of today's map.

Fact and owner: reading.facts, owner `tools/terrain_facts.py:reading_facts` (`tools/facts.py who reading_facts`).

## Acceptance

- The check fails on a made-up case where a drawn floor contradicts a held order fact and passes where it agrees.
- The registry row's `drawn_check` names it; `unchecked_ceiling` falls by one.

## Validation

The new check on a baked world (the coordinator's bake), tests/test_fact_owners.py, quick_gate.

## Decisions and evidence

- Opened by FEAT.514 (2026-12-05 night): its brief allowed "the row with its drawn_check, or a ticket"; a drawn check needs a baked
  world and a Godot run, which that slice's workers may not do.

## Handoff / resume

Updated: 2026-12-05 (night)
Commit: none
Implemented: nothing yet
Validation: none
Next action: pick where the drawn floors are read (a Godot smoke on the built rooms, or the baked land file) and write the check
Blockers / unverified: needs a baked world
