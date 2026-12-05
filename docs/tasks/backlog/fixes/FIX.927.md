---
id: "FIX.927"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Blue Mountains"
---

# FIX.927 — Exit corrections in one language only: drop_no_exits() is GDScript; one corrections table for both (seeding step 2)
Area: exit corrections (`src/shared/map/layout_pipeline.gd` drop_no_exits() :218, :325, :664; `data/overlays/layout_hand.json` no_exits)
Depends on: none
Owner: Blue Mountains
Branch / worktree: fix/exit-corrections-927 (stacked on fix/one-face-portal-924)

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

- 2026-12-05, Bake reshaping agreed the table (storage `houses-sides-1202/exits/FIX927-TABLE.md`): data/overlays/exit_corrections.json,
  rows {room (RoomKey), dir, do: drop | transfer | door_kept, expect, why, ticket}; one Python owner called in read_map() and in
  ingest after raw_rooms() (raw stays raw); ExitRule.correct() in MapCatalogue.load_xml(); the file a `read` input of bake/manifest.py;
  a row not as it expects is reported, never applied. The piece splitter (one piece per room key) is Bake reshaping's, in their merge,
  after this lands.
- Built (Blue Mountains): 36 rows: the 4 hand `no_exits` (MAPEDIT.888, 956, 1183, 1253) as `drop`; the Thorny Brush's 32 one-face
  doors as `door_kept` (the user: "Bushes only let you in, but not out ... Your reading is correct"), so FIX.928's two-face rule
  keeps them. No `transfer` row yet: the Rivendell seek list (Fable's 8) waits for the user's look at the list; the kind is built
  and tested.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: fix/exit-corrections-927
Implemented: the table, ExitRule.correct()/exit_rule.corrections()+corrected(), door_kept in door_face(), mapxml.corrected_exits()
  for read_map() and ingest, the manifest input; drop_no_exits()/no_exits_of()/valid_no_exits(), the `no_exits` field and
  tests/no_exits_smoke.gd deleted; layout_hand.json's 4 no_exits moved into the table.
Validation: test_exit_rule (Corrections: the fixture and the shipped table, 0 reported), exit_rule_smoke (gate), test_fact_owners.
Next action: the gate and the bake; then the Rivendell seek transfers as `transfer` rows once the user has looked at the list.
Blockers / unverified: none
