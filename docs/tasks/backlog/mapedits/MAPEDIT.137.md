---
id: "MAPEDIT.137"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.137"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.137 — The Burned Forest at full size as land rooms, not a miniature: its cell west of 7832 plus rooms north and west

## Request

Request: the user, 2026-10-26, playing main: "The burning forest should take more space. I think it should fit as a non miniature.
In the space where it is placed right now plus some more rooms north and west of it."
Rooms / stable keys: the Burned Forest rooms of MAPEDIT.119 (today a 3x3 miniature in the free cell 1 west of 7832; 7840/7841 above).
Expected result: the Burned Forest drawn at full room size as ordinary land rooms, using its current cell plus free cells north
and west; no miniature. Supersedes MAPEDIT.119's miniature placement (its undo restores the move).

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: MAPEDIT.128-137, branch `claude/mapedit-128-136-havens-road` (taken on at the coordinator's message, 2026-10-26, with the user's addition: "The burning forest apparently does not have 3x3 space, but only 3x2. Unless the room 7830 is moved N W of its current position.")
Map identity: <when relevant>
Authoring frame / displayed frame: the world frame ""; the rooms were in `space:burned-forest` (local lines from Pandora, MAPEDIT.119's miniature).
Edit / owned layer entries: spec `tools/place_by_hand/mapedit137_burned_forest.json`: `space:burned-forest` rejected; the nine rooms `position` lines in world cells 423..425,-61..-59 laid as MMapper's block (7839 7841 7840 / 7838 7837 7836 / 7834 7833 7835, south row first; 7840 against 7832's west side, 7841 in the block's hole as MAPEDIT.119 put it, its elevation -4.6 and climb kept); Dangerous Cliff 7830 one cell north-west to (423,-58), west of 7829 it is up from (its only ways are up to 7829 and down to the deathtrap Falling... 7831, not drawn: its line puts it a storey under 7830's new cell, (423,-58,-1); at its MMapper cell (424,-60) it clashed with Centre of the Burned Forest 7837). Option chosen: moving 7830 (the user's own suggestion); the other option (3x2 plus a cell elsewhere) would have put Back of the Burned Forest 7833 off its west way to 7834. MAPEDIT.119's entry and Pandora's local lines in the space taken out; `mapedit119_burned_forest.json` removed (superseded).
Undo: drop this spec's lines (tag mapedit137-burned-forest) and put back MAPEDIT.119's space entry, the nine rooms' local lines and the 119 spec (the commit before, bdaa19954).
Undo restores: the miniature at 425,-61 (1x1), front 7832 west.
Dependencies / unresolved choices: supersedes MAPEDIT.119's placement; needs a release bake (the land is shaped for the old layout).

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: the nine rooms at full size in their cells; `place_by_hand.py check`: only the up/down pairs (7832-7840, 7840-7841, 7829-7830, 7830-7831) "do not meet", side by side as before.
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: needed (a space rejected, positions changed): its designated writer.
Visual acceptance: off-screen before/after on arch (`~/mume/storage/mapedit128/{b137,a137}/{7832,7837,7830}-*.png`): the block stands at full size; the land under it is not yet shaped (steep cut faces) until the bake. Not accepted.
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: needs the release bake, the found refresh and the user's look.

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
