---
id: "FIX.927"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.925"
closed: "2026-12-12"
---

# FIX.927 — Exit corrections in one language only: drop_no_exits() is GDScript; one corrections table for both (seeding step 2)
Area: exit corrections (`src/shared/map/layout_pipeline.gd` drop_no_exits() :218, :325, :664; `data/overlays/layout_hand.json` no_exits)
Depends on: none
Owner: Blue Mountains
Branch / worktree: records/exits-1205 (this record only)

## Goal and scope

Found by the exits audit (storage `exits-audit/FINDINGS.md`) and Fable's review (storage `exits-audit/FABLE-REVIEW.md`), on the user's word, 2026-12-05: "There seem to be muptiple issues with the exits reading, and thus also with baking. doors, connections. Please, do a 1 to 1 comparison". The map parsers lose nothing (30,035 rooms, 85,939 exits, 0 differences); the faults are in the rules that make one edge from two faces.

`LayoutPipeline.drop_no_exits()` removes hand-flagged exits (`no_exits`, 4 entries) after load, in GDScript only; no Python reader applies it, so the bake's Python steps still see those exits. A corrections layer over exits exists in one language.
Fold into the seeding's step 2 (Fable's order): one corrections table (each entry: the exit, the raw value it expects, the correction, provenance), applied by ONE corrected-exits step that both languages read; `drop_no_exits()` deleted. Candidates already known: the 4 no_exits, 6919 west (MAPEDIT.1362), the Rivendell seek transfers once the user confirms the list (MAPEDIT.1363).

## Acceptance

- Both languages read the same corrected exits (parity test); `drop_no_exits()` gone.
- A correction whose raw value no longer matches the map is reported, never silently applied.

## Validation

The contract test; tools/quick_gate.sh; an edge bake compared with today's (only the named sides change).

## Decisions and evidence

- 2026-12-05, the user (verbatim), on the Rivendell exits and transfers in general: "in general the game supports "no exits" movement. For example diku mud and mume has "enter" and "leave" commands. You can enter a coach from bree to tharbad at speciffic places and times, you can enter rivendell with seek and there is even one waterfall room, where you you can just go north without exit north ( waterfall on the river all east, all north of isengard) This is normal and usually i just did not map the connection from that room into the other."
  So a "seek rivendell" transfer recorded as a plain exit (7491 north, 7488 west, 7492 north, 6972 east, 6977 east, 6978 south, 120216 south, 120218 south: Fable's list) is a mapping slip: a correction in this table turns it into a transfer link (not an exit, not drawn on any side), and the side gets the room in the next cell's exit as its connection. Transfers (enter/leave, the coach, seek, the waterfall) are links of their own kind, never exits.
- 2026-12-05, the user, on the Thorny Brush: "exits back are "oneways" in you enter and there is a door back, closed and hard to open. Bushes only let you in, but not out. Your reading is correct". The road's south exits into the brush stay (one-ways in); the brush's north doors are the closed, hard doors back.

- 2026-12-05, coordinator: filed as a clear bug (no user decision needed); starts after Cities' doorfit (P0) lands, which touches the same edge files.

- 2026-12-05, the user, on a one-way door they remember (verbatim): "I mean, i remember there is a case west of neni bridge, if you go like some west then south into a weird zone, there will be a room with a door to the north, i think bushes. And this exit leads as one way right 1n of the door. When you go north, there is no exit back south" and "Neni i sul bridge all west south i think 2west all south and then on the map some west some north." That is 4602 In Front of a Big Cliff (the one-way cliff zone south of the Old East Road, 17 cells west of the Bridge over the Nen-i-Sul 5012): north HIDDEN DOOR -> 3431 Old East Road, no exit back. The map has it right and the bake draws it as a door with a thicket leaf on both faces: a true one-way door, which keeps its door under this rule.
- Open, separate: the Thorny Brush belt west of the Last Bridge (5174, 5203, 5206, 5207, 5210, 5211, 97466 ...): north DOOR + DELAYED + DAMAGE onto the Old East Road, and the road rooms have a plain south exit back. Under this rule they are no doors unless the road's south exits are wrong rows (then corrections, FIX.927, and the brush doors become one-way doors). To check in the game.

- 2026-12-05, the Coordinator: Dolt is dropped; the user chose option A, "inputs as text in git, SQLite intermediates, the world pack
  plus release.db" (ADR 0256). The one corrections table is a text input in git that both languages read (no Dolt); its file and shape are
  agreed with Bake reshaping first. Owner: Blue Mountains (exits round, last).

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: after FIX.925, FIX.928, FIX.926 and FIX.924 (the last of the exits round): agree the corrections table's file and shape with Bake
reshaping (a bake input), then the one corrected-exits step both languages read (exit_rule.gd / bake/exit_rule.py, FIX.925), drop_no_exits() deleted
Blockers / unverified: none

## Superseded 2026-12-11 by FIX.925

drop_no_exits() no longer exists in src or bake (git grep: only a hand spec's evidence text and docs name it); the one exit rule is ExitRule (src/shared/map/exit_rule.gd) mirrored by bake/shared/exit_rule.py with a parity test (tests/test_exit_rule.py, tests/exit_rule_smoke.gd), done under FIX.925; the map is now its own text seed (ADR 0265), so no separate corrections table is needed. Not checked: the report of a correction whose raw value no longer matches. Closed 2026-12-11 in the Track C triage.
