---
id: "FIX.925"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "896c3293e037 2026-12-05"
stage: "shots"
prove_by: "test_exit_rule.py,exit_rule_smoke"
branch: "fix/exit-predicate-925"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.925 — One exit predicate for both languages: NO_MATCH is no exit in Python (side_record.py) and an exit in GDScript
Area: exit reading (`bake/side_record.py` exit_targets() ~:40; GDScript MapCatalogue/MapPresentation.visible_exit())
Depends on: none
Owner: Blue Mountains (worker)
Branch / worktree: fix/exit-predicate-925 (records/exits-1205 filed it)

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

### Slice 1 (2026-12-05, Blue Mountains (worker), fix/exit-predicate-925)

Implemented: the owner `ExitRule.is_exit()` (src/shared/map/exit_rule.gd: is_exit, finish_flags, exit_of, unlisted, targets; a door
rule of two faces, FIX.928, sits beside it), the mirror bake/exit_rule.py, the parity map tests/fixtures/parity/exit_rule.xml (+ .json:
every exit flag MMapper writes, several targets, a target off the map, NO_EXIT with a target, NO_MATCH + NO_EXIT, a NO_MATCH hidden
door) held by tests/test_exit_rule.py and tests/exit_rule_smoke.gd. Readers changed: MapCatalogue.finish_exit() / targets(),
MapLayout.targets(), MapPresentation.visible_exit() / concealed_exit(), RoomWays.far_end() (now asks the rule: first target of the
rule's), side_record.exit_targets() (NOT_AN_EXIT deleted: NO_MATCH is an exit), room_reading, pandora_match.Index, keys, settle and
44 more `"NO_EXIT" in flags` filters in bake/ and tools/. facts.json row `exit.is_exit` forbids a NO_EXIT/NO_MATCH literal outside the
rule (allow tools/mm2_xml.py, the XML writer). Not the predicate, left: mapxml.read_map() dropping door flags/names and its
either-face `hidden`, room_reading's `unknown` -> `?`, pandora_match's several-target drop, far_end()'s first target (F9); ~15
GDScript `has("EXIT")` reads of the catalogue's flag (they read ExitRule's written answer; one forbid could route them through
visible_exit() later).
Effect (storage houses-sides-1202/exits/FIX925.md): 587 NO_MATCH exits travel in the bake now (459 plain, 103 SPECIAL ...), 567
room sides change exit kind; heights.json letters by apply_exits alone: C->T 4982 E, 111275 E and W, 112273 N; C->L 115167 W;
closed_sides' verdicts may move more. NEEDS BAKE: tests/test_side_record.py test_letters_keep_the_exits_rule is red on these 5
until the landing bake (it is the row's drawn check).
Validation: python tests of every touched module green (test_exit_rule, test_side_record, test_room_keys, test_fact_owners,
test_code_stages, ... 29 suites); facts.py check clean; Godot smoke: see the hand-over.
