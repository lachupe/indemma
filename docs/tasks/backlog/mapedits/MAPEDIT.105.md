---
id: "MAPEDIT.105"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.105"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.105 — Reeds 12118 by the old Smiths' Road bridge (95760): a hut right before the bridge, the wooden and stone bridge parts meet at a right angle with a lip, a green patch on the way

## Request

Request: the user, 2026-10-25 (only the title was filed): a hut right before the old Smiths' Road bridge by Reeds 12118; the wooden and
stone bridge parts meet at a right angle with a lip; a green patch on the way.
Rooms / stable keys: Reeds 12118 (280,-170, SHALLOW); the Great Causeway of the Road of the Smiths: The Great Causeway 12139 (277,-170),
Ruined Bridge on the Causeway 12138 (278,-170), On the Great Causeway 12133 (279,-170, "The road curves from the west toward the south"),
On the Great Causeway 12132 (279,-171), Road of the Smiths 12131; under it (MMapper storey -1, two cells west): Under the Causeway 95760,
Debris Pile 95761, Under the Causeway 95762 and 99350; A Dark Plunge 119686.
Expected result: no hut; the causeway one stone structure whose west and south arms meet without a step; the rooms under it under it.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: MAPEDIT.80, 105, 33 step 2; branch claude/mapedit-80-105-33 (worktree .claude/worktrees/mapedit-80-105-33)
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: what was drawn (captures 12118/12133-play on main): the "hut" was found.json's house space:under-the-causeway
(rule S-7, a building of 4 roofed rooms, entered from Reeds 12118's way west), standing beside the causeway's east end; 12132 read as a
wooden span (readings.json `bridge@north`, "material not stated in this room ... probably stone") meeting 12133's east-west stone span
at a right angle, a grass strip between their ends.
1. tools/place_by_hand/mapedit105_causeway.json: space:under-the-causeway rejected; its four rooms stand under the causeway's spans,
   at the river's level, two cells east of MMapper's cells (as MAPEDIT.89's Beneath a Small Bridge): 95760 in 12133's cell, the Debris
   Pile 95761 (the south quarter) and A Dark Plunge 119686 (water, its cell's middle half) in the Ruined Bridge 12138's cell, whose words
   pile "a great mound of heavy debris" under the span, 95762 in 12139's, 99350 in 12132's. Every one of their MMapper ways now meets:
   Reeds 12118, Forglanduin River 12130, Marshy Ground 12190, the rivers 99343 and 12379, the Oak Grove 99352, each other.
2. data/overlays/readings.json, two hand entries: 12132 (mume:190577) `bridge:stone@north` (was `bridge@north`); 12133 (mume:9889646)
   `bridge_cross:stone`, a stone deck where the west and south arms meet (was `bridge:stone`, axis unclear).
Undo: drop the lines tagged "(tools/place_by_hand.py, mapedit105-causeway)" and space:under-the-causeway's rejection from
data/overlays/layout_hand.json; put back the two readings.json entries their notes quote ("Was: ...").
Undo restores: the house drawn by the rule (found.json unchanged), the rooms at their rule places, 12132 wooden, 12133 an unaligned stone span.
Dependencies / unresolved choices: none. "A green patch on the way" read as the grass strip between the two spans' ends (see the captures).

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: met headless. Census (tools/arrow_census.gd, main 81d5507ca -> branch): 13 ways that crossed into the
house (jumps) now walk; one new arrow, the Debris Pile 95761's way south to A Dark Plunge 119686 (MMapper gives the pile north AND
south to the same plunge; one of the two must stay a line); the plunge's two old arrows (12189 south, its own way south to 12379) stay,
since a water room keeps its cell's middle and cannot take a half cell; map arrows 291 -> 292. No new overlap but the four rooms in the
spans' cells (as MAPEDIT.89). The four rooms are INDOORS on the map: readings.json hand entries (environment outdoor, sky open) keep them
from being drawn as a roofed hall over the causeway (the first after capture showed that).
Focused checks / batch quick gate: place_by_hand.py check: every way of the four rooms meets; the batch gate in the handoff.
Found refresh: not needed (hand lines and a rejection; found.json's space stays, turned down by the hand layer).
Visual acceptance: off-screen captures (12118-play, 12133-play, 12138-playE, 12118-wide): no hut; the causeway one stone L, its south
arm stone, no step or grass strip at the corner; columns under the spans. Not inspected by the user. Pictures: https://claude.ai/artifact/CjiYgokSA3M7t8HriCkBv9
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: needs-verification; the user's look in the game.

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-27, after landing (4d6caead1): the release bake's verify failed on the Debris Pile** ("paint.bin: the plates' centres painted
as their floors ... ['95761']"): the pile's quarter cell, between A Dark Plunge's water (a water room keeps its cell's middle half) and
the river south, was painted as water at its centre. Fix (branch claude/mapedit-105-pile): the pile takes the whole cell under the Ruined
Bridge 12138, as the other three rooms under the causeway take theirs; the plunge's hand line is dropped, so it keeps its rule place
(276,-169.25), as before MAPEDIT.105. Cost: the pile's ways north and south to the plunge are lines (arrows), as are the plunge's own two
(12189's way south to it, its way south to 12379), which were arrows before MAPEDIT.105 too. Undo of this step: the two lines as landed
in 4d6caead1.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
