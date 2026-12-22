---
id: "FEAT.563"
kind: "feature"
status: "superseded"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.582"
closed: "2026-12-21"
---

# FEAT.563 — After the group reading gr-1: apply it: instance profiles, contradictions report, Emyn canyons, ambient effects and critters
## Goal and scope

The user, 2026-12-08 (exact words): "Note what has to be done after gr study in a ticket and write it down, assign high
prio!" Raised to P1 on that word.

The group reading gr-1 (FEAT.225; branch feat/reading-v2-225) read 1,533 groups through the Batch API for $23.90
(584 hills, 433 instance groups, 375 forest patches, 95 canyon runs, 46 waterfalls): relations 4,140, around 4,843,
happening 1,871, effects 3,747, fits 1,858, answers 3,774, one profile per group. Stored in
data/world/readings/groups/ (groups.jsonl.gz, index.json: room key -> groups). Raw answers: keep/readings/gr-1/
full-1208. State note: <storage>/gr1/NOTES.md. Already applied on that branch: the room sounds (FEAT.531 table,
6,383 -> 10,302 rooms with point sounds).

What is left, in this order (one track; each priced before it starts):
1. **One profile per big instance.** Instances read in parts (`space:...#N`, e.g. the Troll Caves in 9 parts, Fornost
   Erain, the Blue Mountains halls) get one rolled-up profile: material, air, things throughout, the sound bed,
   creatures, and the parts that differ, with the rooms of each part (a short Batch roll-up over the parts' profiles,
   about $1). The profile is keyed by the space id, so rooms added to the instance later inherit it.
2. **The contradictions report.** The map's own words against today's layout: gr-1 relations (above/below with a size,
   wall_between, opens_to, overlooks) and contradictions compared with the resolved layout (tools/space_dump.gd --all)
   and land_compile's h_rel; grouped by place, with quotes; each confirmed case becomes a MAPEDIT ticket.
3. **The Emyn canyons into MAPEDIT.1148.** gr-1's evidence: Gully and Ravine, Deep Fissure and Black Canyon lie UNDER
   the Mirkwood forest floor ("the ravine sinks downward beneath the forest floor", "dark vines that hang down from the
   forest floor far above", "the ancient trees of Mirkwood looming unseen above"), running north-south; Gully Slope is
   below Forest in the Hills. Write it into MAPEDIT.1148 as the placement evidence (a storey or more under the gap's
   forest rooms) for the user's decision.
4. **Tickets, priced before anything is built:** (a) an ambient visual effects player and its catalogue (drips, spray,
   mist, smoke, sparks, dust, falling leaves, fireflies, torch flicker, light shafts, glowing fungi) reading a room
   effects table made from gr-1 effects and profiles, like the room sounds; (b) ambient critters (bats, crows, birds,
   fish, insects) that do not fight or block.
5. Also from gr-1: the fits and around rows as a suggestions list per kind (accepted per kind, kind_decisions.json) and a
   shopping list of kinds nothing draws; per-area curator cards in the Blue Mountains form.

## Acceptance

- Every instance read in parts has one profile keyed by its space id.
- The contradictions report exists, grouped by place with quotes, and its confirmed cases are MAPEDIT tickets.
- MAPEDIT.1148 carries the gr-1 Emyn evidence.
- The effects player and critters tickets exist with a price and the gr-1 counts behind them.

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Slice 1 (2026-12-09, branch feat/gr1-apply-563)

The user, 2026-12-09: "About gr-1, if you are happy with the reading, continue".

1. Done. `tools/readings_group.py rollup`: 8 places read in parts (the Troll Caves 9 parts, Fornost Erain 9, the
   Dwarven Halls of the Blue Mountains 5, A Space in Fornost 3, and four of 2) each have one profile under the bare space
   id, with its `parts`, in data/world/readings/groups (1,541 groups); the index gives every room of the place that id.
   Batch run keep/readings/gr-1/rollup-1209, $0.13. The room sounds were remade from it (10,302 -> 10,445 rooms with
   point sounds: a place's bed heard `throughout` now reaches all its rooms).
2. Done as a report; the cases wait for judging. `tools/readings_contradictions.py`; report in indemma-knowledge
   readings/gr-1-2026-12-08/contradictions.md: 1,322 height relations judged, 975 agree, 33 reversed, 36 level, 10 wall
   pairs joined by an open exit, 62 named by the reader. The 33 reversed pairs are MAPEDIT.1416's cases. Not compared:
   `opens_to` and `overlooks` (the layout dump holds no sight lines) and pairs drawn in two frames (221).
3. Done. MAPEDIT.1148 carries the evidence.
4. Done. FEAT.571 (the room effects table and player, about two worker-days) and FEAT.572 (ambient critters, about one
   and a half on top), each with the gr-1 counts.
5. Partly. The suggestions list by theme is in indemma-knowledge readings/gr-1-2026-12-08/suggestions.md (1,858 `fits`
   rows, 20 themes, 622 rows not matched by the word list). Left: the shopping list (the themes against the prop
   catalogue: which have no model) and the per-area curator cards in the Blue Mountains form.

## Superseded 2026-12-21 by FEAT.582

Steps 1 to 4 are done; step 5 is FEAT.582, the user's own follow-up ticket. Audit 2026-12-21, reviewed by Fable.
