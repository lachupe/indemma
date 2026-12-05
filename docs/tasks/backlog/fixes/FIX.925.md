---
id: "FIX.925"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.925 — One exit predicate for both languages: NO_MATCH is no exit in Python (side_record.py) and an exit in GDScript
Area: exit reading (`bake/side_record.py` exit_targets() ~:40; GDScript MapCatalogue/MapPresentation.visible_exit())
Depends on: none
Owner: unassigned
Branch / worktree: records/exits-1205 (this record only)

## Goal and scope

Found by the exits audit (storage `exits-audit/FINDINGS.md`) and Fable's review (storage `exits-audit/FABLE-REVIEW.md`), on the user's word, 2026-12-05: "There seem to be muptiple issues with the exits reading, and thus also with baking. doors, connections. Please, do a 1 to 1 comparison". The map parsers lose nothing (30,035 rooms, 85,939 exits, 0 differences); the faults are in the rules that make one edge from two faces.

MMapper's NO_MATCH exit flag is read as "no exit" by `bake/side_record.py` and as an exit by GDScript, so the bake's side letters in heights.json disagree with what the game draws: up to 568 walkable sides (722 NO_MATCH exits, 515 NO_MATCH both ways; 79 hidden doors among the 647 the audit counted). In MMapper NO_MATCH is a mismatch hint, not "concealed" (Fable's review).
Fix at the source: ONE exit predicate (is this face an exit, drawn as what) owned in one place, called by both languages (a GDScript owner with a Python mirror under a parity test, as `room.key`), the private readers deleted.

## Acceptance

- One owner of "is an exit" with a parity test GDScript <-> Python over every exit of a made-up map holding each flag.
- NO_MATCH is an exit in both (Fable: as GDScript draws it today).

## Validation

The contract test; tools/quick_gate.sh; an edge bake compared with today's (only the named sides change).

## Decisions and evidence

- 2026-12-05, coordinator: filed as a clear bug (no user decision needed); starts after Cities' doorfit (P0) lands, which touches the same edge files.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: list every reader that decides 'exit or not' (FABLE-REVIEW.md: finish_exit(), mapxml.read_map(), room_reading.load(), side_record.exit_targets(), pandora_match.Index, RoomWays.far_end()), then the owner and parity test
Blockers / unverified: none
