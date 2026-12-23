---
id: "FIX.1435"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "UX & UI track: finish and land"
verification: {"scenario": "Editing a labelled, an off and a {$1} rule in Line fate keeps what was not edited"}
topic_plan: "self"
fast_check: "tests/line_fates_smoke.gd"
deep_check: "tests/client_settings_smoke.gd"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["line_fates_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Client session", "Game UX/UI", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:05:32Z"}
---

# FIX.1435 — Line fate: an edit loses the rule's label and a mark's {$1} part and switches an off rule on
## Goal and scope

line_fate_dialog.gd:165 rule_lines() builds the edited rule from the window's fields only.
Outcome: an edit changes what the player changed and nothing else.

## Acceptance

- Editing a rule with a label, a mark with a {$1} part or a rule that is off keeps the label, the part and the off state.

## Validation

New checks in tests/line_fates_smoke.gd.

## Decisions and evidence

Found and confirmed by reading in the review of FIX.1420 (<storage>/topics/ux-review-1221/review-1420.md), 2026-12-22. Older than that branch.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build on fix/settings-rules-1222, after its reworked replace_files()
Blockers / unverified: none

## Reworked 2026-12-22

fix/settings-rules-1222 @ 08ca1b662a: saving is one job on the writer thread (RulesWriter), nothing waits on the main thread but the quit; the last three backups per file stay. Never compiled or run. Next: second look, then tests.

## Second look 2026-12-22

One fault left: the off state comes from the row as last drawn (review-1420b.md, finding 1). In repair.

## Note 2026-12-22

Repaired after the second review: held edits are carried over every replaced file, a restored file is a byte copy, Edit asks the engine for the rule as it is now. Branch fix/settings-rules-1222 @ 6030f60d08, two reviews done, tests queued.

## Note 2026-12-22

fix/settings-rules-1222 does not land. Client's merge/client-1222 does not cover this ticket (line_fate_dialog.gd unchanged there). To do: a small branch on top of merge/client-1222 once it is handed over, one save per edit on its tree.save, keeping label, {$1}, off state and the rule's own file (an edit now moves a character's rule to Core). Source to carry over: rule_now, change_rules, take_back in fix/settings-rules-1222 @ 6030f60d08. Comparison: <storage>/topics/ux-review-1221/rules-overlap.md.

## Reviewed 2026-12-22

Two looks by one fresh reviewer: LAND at 35805080df, once line_fates_smoke, log_hookup_smoke, rule_save_smoke, config_include_smoke, client_settings_smoke and scripts_compile_smoke pass. Merged into merge/client-1222 (cd504c9ae9) and lands inside it. Tests run on that merged commit.

## Tested 2026-12-22

On merge/client-1222 @ a5b0c00eb3 the touched smokes are green (line_fates, log_hookup, rule_save, fight_sounds, reactions, first_setup, client_settings, architecture, scripts_compile and 21 more; logs in <storage>/client-1222/touched). Open: the full Godot run at the word of the coordinator, a last look at the final commit, PLEASE LAND.

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: line_fates_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
