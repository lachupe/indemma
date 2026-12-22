---
id: "MAPEDIT.32"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.32"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.32 — Small Hut (7730): squeeze it into a miniature; it takes too much map for what it is

## Request

Request: the user, 2026-10-15, after looking at MAPEDIT.7 in the game: "7730 correct, however I'd still squeeze this
room in and make it a miniature. It just takes too much space on the map for what it is."
Rooms / stable keys: Small Hut (7730, the Ettenmoors, 405,-57), its exits south to Base of a Cliff (7623) and up
(CLIMB) to 7731; today a full-cell stone house with a snowy roof standing over 7623's north edge.
Expected result: the hut drawn as a small miniature (a hut's size, not a cell) in or beside 7623, its ways south and
up kept; the freed cell given back to the land.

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

## Undone (the user, 2026-10-17, review 13; worker B, branch height/rules-build)

The user: "Actually, this makes no sense. 7730 can be a full room to the north. There is an exit up after all." The hand
miniature `house:hand:small-hut-7730` (MAPEDIT.32 / L16, MAPEDIT.58) is out of data/overlays/spaces.json and out of the spec
tools/place_by_hand/layout_batch.json (by name; nothing re-applied). 7730 Small Hut stands again in a whole cell of its own north
of 7623 (its MMapper cell 404,-57), "poorly constructed at the base of a cliffside"; its up exit to 7731 is a way between rooms
side by side, drawn by the grid's way forms (MapElevation.grid_ledge()). Needs the found refresh (`found.json` bake input still
holds the squeeze, "7730": [403.69,-58,0.625,0.5]) and a bake: the designated writer and worker A.

## Handoff (map-edit batch, 2026-10-23)

Updated: 2026-10-23 (CEST), branch mapedit/batch-1023 (worktree mume3d-mapedit-1023; batch MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78)
What changed: Nothing new written: the user's last word here (2026-10-17, review 13: "7730 can be a full room to the north. There is an exit up after all.") undid the miniature, and main already has it: Small Hut 7730 a whole cell at (404,-57), north of Base of a Cliff 7623 (404,-58), both one cell west by the Bruinen shift (tools/place_by_hand/bruinen_shift.json); no hut miniature in the layer. Shared with MAPEDIT.58, which names the same hut: done once, here.
Checks: place_by_hand.py check tools/place_by_hand/layout_batch.json: 7730 south to 7623 meets; 7730 up to 7731 Craggy Plateau (405,-57) side by side, a climb drawn by the grid's way forms (one stair per vertical way), as the user's "exit up" says.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: not needed
Visual acceptance: not inspected; the user should look at the hut in its own cell north of 7623 and its climb east up to 7731.
Next action: the user's look in the game.

**2026-10-24 audit:** see MAPEDIT.58.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
