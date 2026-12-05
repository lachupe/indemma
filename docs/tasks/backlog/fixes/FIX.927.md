---
id: "FIX.927"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.927 — Exit corrections in one language only: drop_no_exits() is GDScript; one corrections table for both (seeding step 2)
Area: exit corrections (`src/shared/map/layout_pipeline.gd` drop_no_exits() :218, :325, :664; `data/overlays/layout_hand.json` no_exits)
Depends on: none
Owner: unassigned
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

- 2026-12-05, coordinator: filed as a clear bug (no user decision needed); starts after Cities' doorfit (P0) lands, which touches the same edge files.

- 2026-12-05, the user, on the Thorny Brush (verbatim): "I mean, i remember there is a case west of neni bridge, if you go like some west then south into a weird zone, there will be a room with a door to the north, i think bushes. And this exit leads as one way right 1n of the door. When you go north, there is no exit back south". The map has it otherwise: each Thorny Brush room (5174, 5203, 5206, 5207, 5210, 5211, 97466 ... west of the Last Bridge) has north DOOR + DELAYED + DAMAGE one cell onto the Old East Road, and each road room has a plain south exit back (no flags). If the game has no exit back, those south exits are wrong rows: corrected away in the corrections table (FIX.927), the brush doors become one-way doors and keep their door by this rule. To confirm in the game before correcting.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: waits for the seeding design (bake model, Dolt trial); then the table and the one step
Blockers / unverified: none
