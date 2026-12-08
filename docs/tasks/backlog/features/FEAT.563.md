---
id: "FEAT.563"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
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
