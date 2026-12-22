---
id: "MAPEDIT.104"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.104"
owner: "unassigned"
closed: "2026-11-18"
---

# MAPEDIT.104 — The Dwarven Halls of the Blue Mountains: its ways in as Portals; a special entrance model later

## Request

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:the-dwarven-halls-of-the-blue-mountains (portal; 121 rooms; 4 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 86 west | Marble Staircase (86) | An Inlaid Stone Walkway (85) | model | front |
| 102654 south | Curving Passageway (102654) | Curving Passageway (102653) | model |  |
| 17647 up | Mine Shaft (17647) |  | stairwell |  |
| 84 west | A Big Pond (84) | A Small Park (17652) | model |  |

No existing record.
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: FEAT.108 (generated door leaves and special entrance models); FEAT.105. Open: which way is the main (front) one, the look per way (model, door, window, stairwell).

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: the user's choice of the main way in and the look per way is recorded; not checked yet.
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Closed 2026-11-17: merged into FEAT.178

The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal to close the outdated ones, "Yes, do both".
The request words are copied verbatim into FEAT.178 (section "Merged in 2026-11-17: MAPEDIT.104 ..."); this record is kept as evidence, status superseded by FEAT.178.
