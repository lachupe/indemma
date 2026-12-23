---
id: "FIX.1421"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UX & UI track: finish and land"
verification: {"scenario": "A failed save in Line fate leaves the earlier rule standing and working; a good edit leaves one rule"}
topic_plan: "self"
fast_check: "the ticket's new headless test"
deep_check: "tests/client_settings_smoke.gd"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["line_fates_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Client session", "Game UX/UI", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:05:32Z"}
---

# FIX.1421 — Line fate: an edit writes the new rule before the old one goes
## Goal and scope

Request: the user, 2026-12-22: "Review all older dialogs, look for bad design, UI style not compatible with, for example Settings." Found by that review, by reading.

`LineFateDialog.save()` drops the rule being edited before the new one is written. When writing fails, the player reads "Not saved" and
the old rule is gone too.

Outcome: a failed save leaves the old rule as it was. The new rule is written first, or both changes go in one write.
Out of scope: the window's redesign.

## Acceptance

- With a save that fails, at the first line or a later one, the earlier rule still stands and works.
- A successful edit leaves one rule, not two.

## Validation

A headless test whose save_rule fails at the first and at the second line.

## Decisions and evidence

`<storage>/topics/ux-review-1221/dialogs-review.md`, section 4; checked again in the code at f8f05de054 by the UX session.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build
Blockers / unverified: none

## Built 2026-12-22

fix/settings-rules-1222 @ 2f8b07d4ad (FIX.1420 at 0a10d3ca01, FIX.1421 at 2f8b07d4ad), base main bce1b9c746, never compiled or run. Next: fresh review, then tests.

## Review 2026-12-22

Fix first (<storage>/topics/ux-review-1221/review-1420.md): the save waited on the main thread; it becomes one job on the writer thread. The rollback's result is checked. Decided by the UX session, reversible: the last three backups per file are kept (.bak, .bak2, .bak3). Same branch also takes FIX.1434 (assistant's import) and FIX.1435 (Line fate loses label, {$1} and off state).

## Reworked 2026-12-22

fix/settings-rules-1222 @ 08ca1b662a: saving is one job on the writer thread (RulesWriter), nothing waits on the main thread but the quit; the last three backups per file stay. Never compiled or run. Next: second look, then tests.

## Note 2026-12-22

Repaired after the second review: held edits are carried over every replaced file, a restored file is a byte copy, Edit asks the engine for the rule as it is now. Branch fix/settings-rules-1222 @ 6030f60d08, two reviews done, tests queued.

## Note 2026-12-22

fix/settings-rules-1222 does not land. Client's merge/client-1222 does not cover this ticket (line_fate_dialog.gd unchanged there). To do: a small branch on top of merge/client-1222 once it is handed over, one save per edit on its tree.save, keeping label, {$1}, off state and the rule's own file (an edit now moves a character's rule to Core). Source to carry over: rule_now, change_rules, take_back in fix/settings-rules-1222 @ 6030f60d08. Comparison: <storage>/topics/ux-review-1221/rules-overlap.md.

## Note 2026-12-22

Agreed with Client: gaps 1, 2, 3 and 12 of rules-overlap.md (Line fate dialog) are ours, on top of Client's branch; Client sends the SHA with its hand-over and mends gaps 4, 5, 6, 10, 11 itself.

## Note 2026-12-22

Can start now: Client handed over feat/client-language-1222 @ 407759b05b7c8f802bcffddab2fb63cdfb513307 (lands after the 13:00 bake; replaces merge/client-1222 as the base). Build this ticket and FIX.1435 (Line fate loses label, {$1} and off state) as one small branch on it: gaps 1, 2, 3 and 12 of rules-overlap.md. Gaps 4, 5, 6, 10 and 11 are fixed in Client's branch.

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
