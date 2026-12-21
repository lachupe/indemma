---
id: "FEAT.582"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.582 — gr-1 follow-up, the rest: prop shopping list, curator cards, 33 height cases and the Emyn canyon placement
## Goal and scope

The user, 2026-12-09, on the open rest of the gr-1 follow-up (FEAT.563) and the Emyn canyon placement
(MAPEDIT.1148): "Put all of this in a ticket, we should to this in extra session. I do not know atm".

This ticket is the brief for that separate session. It starts after the branch feat/gr1-apply-563 (FEAT.563 slice 1)
has landed: the group readings with the eight rolled-up places, the contradictions tool, MAPEDIT.1416, FEAT.571 and
FEAT.572 all come with it. Four parts, each can be done alone:

1. **Prop shopping list.** The group reading's suggestions by theme (indemma-knowledge,
   readings/gr-1-2026-12-08/suggestions.md: 1,858 `fits` rows, 20 themes, 622 rows the word list did not match) set
   against the prop catalogue: per theme, which models we have, which are missing, how many rooms ask for each. The
   missing ones become model request rows (skill indemma-request-model), nothing is ordered without the user's word.
2. **Curator cards per area.** One card per area in the form used for the Blue Mountains (FEAT.285, skill
   indemma-curate-rooms): what the area is, what its rooms share, what the reading says it should hold and sound like.
   The cards go to indemma-knowledge.
3. **The 33 reversed height pairs.** MAPEDIT.1416 lists 33 pairs of rooms where the words say one room is above the
   other and the drawn land has it the other way by a metre or more. Judge each: the reading is wrong (drop the
   relation), the land is wrong (a hand elevation, never a storey for an outdoor room), or both are right (two frames,
   a view across). Decide single rooms from the reading and record why; ask the user only where a whole place changes.
4. **Emyn-nu-Fuin canyons.** MAPEDIT.1148 carries the evidence from the group reading: the three canyons (Gully, Deep
   Fissure, Black Canyon) lie under the forest floor, in that order of depth, not beside the forest rooms. The
   placement itself waits for the user (the question below).

Fact and owner: none new; part 3 writes hand elevations through the hand overlay, part 4 through the map-edit tools.

## Answer 2026-12-09

Asked: Emyn-nu-Fuin: shall the three canyons be placed a storey or more under the gap's forest rooms, as slots whose tops are
openings in the forest floor (Gully highest, then Deep Fissure, Black Canyon lowest), instead of beside them?

The user, 2026-12-09: "I have no idea how you would put the canyon beneath, but would be very curious to see that. If
the descs suggest where the canyons also run, where they come up - go ahead. Currently the canyons we failed to place
are either instances or packed in some nasty way".

So: place the three canyons under the forest floor, on the condition that the room descriptions say where each runs
and where it comes up; where they do not, MAPEDIT.1148 records what is missing and the canyon stays as it is. The
result is for the user's look ("very curious to see that").

## Acceptance

- The shopping list names, per theme, the models we have and the ones missing, with room counts; the missing ones
  have request rows.
- Every area the group reading covers has a curator card in indemma-knowledge.
- Each of MAPEDIT.1416's 33 cases has a verdict and, where the land was wrong, a hand entry with its reason.
- The Emyn canyons are placed as the user answers, or MAPEDIT.1148 records why not.

## Validation

Parts 1 and 2 are text: no gate. Parts 3 and 4 change the land: quick gate, then the landing package's bake; a look at
the changed rooms after it.

## Decisions and evidence

- FEAT.563's "Slice 1" block: what is done and where each result lies.
- indemma-knowledge readings/gr-1-2026-12-08: README, contradictions.md, suggestions.md.
- Not settled by the words (MAPEDIT.1148): how many storeys deep each canyon is, and where under the gap each lies
  east to west.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none; nothing started
Implemented: nothing
Validation: none
Next action: a separate session takes part 1 first (cheapest, no bake), after feat/gr1-apply-563 has landed
Blockers / unverified: part 4 waits for the user's answer

## Refresh 2026-12-22

Ready: feat/gr1-apply-563 is on main (43657bccb1, 2026-12-09). Part 1 can start. Part 4 still waits for the answer above.
