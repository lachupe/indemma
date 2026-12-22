---
id: "FIX.443"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/doors"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.443 — Door names and exit kinds are not read by the edge bake: iron gates get a timber leaf
## Goal and scope

The bake names `iron_gate` in bake/side_frame.py GATE_LEAVES but nothing produces it. Every door MUME names (gate, grate, portcullis, iron door, trapdoor, curtain) gets the kit's default leaf: Tharbad's Warehouse gate (11601) is a timber leaf, and a trapdoor/"darkness" exit becomes a grey slab (FIX.430's class). The reading that would decide it, the exit's door name plus the room's words plus the reading's `exits.kind` / `exit.door` (14,534 and 2,983 rows, read nowhere for looks), is not consulted.
Fix (bake, edge step): a small door-name reading feeding `leaf_said`/material and frame (iron_gate, grate, portcullis, trapdoor, archway, gap_in_hedge). Also move the runtime's word-decided entrance model, furniture piece and size, cloth, and the hedge gate (room_sides.gd:238) into the bake's door record, so the runtime only hangs them. Phase 1 of docs/current/plan-landscape-2026-11.md.

## Acceptance

- A door named iron gate / grate / portcullis / trapdoor gets that family's leaf from the bake; unit test per family.
- `DoorLook` carries `piece`, `size`, `cloth`; the portal carries `model`; runtime reads them (no word tables under src/runtime for looks).

## Validation

Unit test per family in tests.test_side_compose; door census; picture of 11601 and 12926 down.

## Decisions and evidence

Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md finding 6; fable-bake-review-2026-11-10.md findings 4-5; fable-render-land-plan A7. Related: FIX.430, FIX.434, FEAT.217. Owner P2.2; the runtime deletions are Follow up. Phase: 1.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: on branch fix/443-door-names (see the hand-back sha)
Implemented: DoorLook.read_of() / read_leaf() read the door's name and the room reading's exit row (data/door_reads.json, tools/readings_exits.py from data/world/readings; DoorReads, EdgeWays._door_reading()): iron gate and grate hang the bars (iron), portcullis, trapdoor a plank lid (iron over a grate), archway and gap_in_hedge nothing, a nameless reading gate in a wall the timber gate, a curtain the hanging; the name wins. Warehouse 11601 north is now the iron gate. Census (door records, preview bake against the branch base): iron_gate leaf 12 to 51, timber_gate 86 to 111, none 2 to 16, hatch/trapdoor over grates iron. Per family before to after: gap_in_hedge none 0 to 22; gate timber_gate 15 to 81; iron_gate iron_gate 12 to 51; archway none 0 to 9; grate lids iron 0 to 10.
Validation: door_look_smoke (one row per family, name over reading), preview_bake edges,sides, captures of 11601 (iron bars in the arch), quick_gate passed.
Next action: the reading rows also bring `piece`/`size`/`cloth` moves (acceptance 2) are not done here; props_bake/land does not need to run, door_reads.json is a plain generated file (rerun tools/readings_exits.py when readings change).
Blockers / unverified: the runtime word tables for entrance model, furniture and hedge gate (room_sides.gd:238) are not moved; portcullis row 11598-style faces that are wall-family slabs keep the slab.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: data/door_reads.json and DoorLook.read_of landed; iron_gate in tools/found_gd/edges/door_look.gd:4; FIX.794 owns doors
