---
id: "PERF.49"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-02 CET
Commit: none
Implemented: nothing
Validation: none
Next action: when the client track resumes
Blockers / unverified: no measurement yet of the real cost
