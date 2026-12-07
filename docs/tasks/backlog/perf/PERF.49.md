---
id: "PERF.49"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "b14a664bf52d 2026-12-05"
stage: "shots"
prove_by: "client_actions_smoke,command_engine_smoke,gag_engine_smoke"
branch: "perf/49-actions-once"
stage_note: "prove red on 2bf649aade only on the exit LEAK count when run alone (checks pass); waits for FIX.986 (the exit walk stops before the script keeper)"
---

# PERF.49 — CommandEngine: gag_of() and hear() rebuild effective_actions() for every line
## Goal and scope

Found by the Release build session's audit of the client language (2026-12-02). Every Log entry
(ImportantLog.add_line() -> CommandEngine.gags_entry() -> gag_of()) and every line MUME sends (hear()) calls
effective_actions(), which walks every layer and duplicates every action (_shown_action()): O(lines x actions)
dictionary copies, heaviest in combat spam with many actions. Owned: src/runtime/hud/command_engine.gd.

## Acceptance

- The effective actions are built once per change (the `changed` signal, restack()) and read by gag_of() and hear();
  no per-line duplicate.
- Measured: the time of gag_of()+hear() for a burst of lines with ~100 actions, before and after.

## Validation

command_engine_smoke, gag_engine_smoke, config_include_smoke; a timing probe (warn only, not a gate check).

## Decisions and evidence

- Not fixed with FIX.801: a cost, not a wrong result (the Coordinator, 2026-12-02: file, do not fix now).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: branch perf/49-actions-once
Implemented: CommandEngine._actions_built() is the one builder of the effective actions, kept until rules_edited() (the
engine's own `changed` signal, a layer set, restack(); #import calls it after writing a profile directly). hear() and
gag_of() read prebuilt on-lists with compiled patterns: no per-line walk or copy.
Validation: client_actions_smoke built_once() (1000 lines, no edit: no build; an edit heard on the next line);
headless probe, 100 actions (50 gags, 50 actions), 2000 non-matching lines of gag_of()+hear(): 330 us a line before,
68 us after (storage/perf/perf49-1205/).
Next action: land
Blockers / unverified: none
