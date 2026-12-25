---
id: "MAPEDIT.31"
kind: "mapedit"
status: "done"
priority: "P3"
area: "geometry/presentation"
legacy_id: "MAPEDIT.31"
owner: "unassigned"
track: "House kit track"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.31 — Hall of Lore, Moria: black marble columns and the fountain with a statue in the middle

## Request

Request: the user, 2026-10-15: "Btw Hall of Lore in moria. Columns should be black marble or so. In description
And there must be a fountain with a statue in in in the middle. Worth rendering based on the description some day"
(P3: "some day").
Rooms / stable keys: Hall of Lore, eight rooms: 37246 (mume:6766475), 37247 (mume:13710218), 37248 (mume:784501),
37249 (mume:2407817), 37250 (mume:13812583), 37251 (mume:8791601), 37252 (mume:14736968), 37253 (mume:217249).
The words: 37246/37250 "thick black columns of polished marble which hold up quadripartite vaults"; 37252 "Columns
of shiny black marble ... There is a large fountain in the middle of the hall, just north of here"; 37248 "a large
fountain is directly south"; 37251 "Huge black monoliths raising up and touching the ceiling. Blocks of quarts act
like huge mirrors set in the ceiling"; 37247/37249/37253 pillars about fifteen feet round, a hundred feet high,
carvings and tapestries about 75 feet up.
Expected result: the hall's columns in polished black marble; a large fountain with a statue in the middle of the
hall (between 37248 and 37252); later the vaults' height and reliefs per the words.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24 audit:** notable-place model ticket (special model, generated door leaves later).

Triage 2026-11-07 (map-edit coordinator): another track's: models FEAT.178.

## Model plan (2026-12-11)

- Thing: `prop:statue-prominent-remaining (the pool statue of 37254); columns FIT prop:bm-obsidian-pillar (installed)`
- Classification: ALREADY-WANTED
- Place: map rooms 37246-37253 Hall of Lore and 37254 Pool of Kheled-zaram (Moria): black marble columns and the fountain with a statue
- Culture: dwarven (Khazad-dum, Durin's Mansion)
- Tone: grand, ancient, polished black marble, sacred
- Existing models checked: request list rows prop:statue-prominent-remaining (37254 pool statue named), prop:bm-obsidian-pillar (installed, a dwarven obsidian column), prop:fountain-grey-stone-town and -white-carved (installed, town fountains)
- Verdict: Fountain statue: the statue row has it (MAPEDIT.31 added; split to one thing per statue when picked). Columns: the installed dark dwarven pillar may fit, judge by look; no row.
- Importance: P3

Waits on model: prop:statue-prominent-remaining

## Status 2026-12-23

Looked into today; it waits on a model: a prominent statue. hand: 16 obsidian pillars, fountain at [3.7,3.7] 2.6 m, dwarf statue apart at [-3.7,3.7] 4.8 m; words: "a tall statue in the middle of the pool"; guard none

## Outcome 2026-12-24: met

The obsidian pillars and the statue fountain are on main (readings.json 37246-37253). Needs a picture of the hall.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked (status unchanged, in verification). Pillars and fountain are on main. Stage 1a: one picture from 37248 towards 37252. The hall's height waits for stage 6. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
