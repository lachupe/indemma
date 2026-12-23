---
id: "FIX.1229"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"scenario": "No lambda connect inside a static func in src/ without an owner node; a check forbids it"}
topic_plan: "self"
fast_check: "the new check"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "cf0d82c5c428", "verdict": "land", "check": ["test_static_lambda_connect.py"], "source": "<storage>/topics/bugfixing-1223/review-small.md; review started by the Bugfixing session, which led the builder", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "DeepSeek worker; small follow-up edits by the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/bugfixing-batch2-b-1223@ab81e8e34c245337a736767e20f0ae52fc1b1657"
worktree: "mume3d-bf-small"
stage_note: "In the second batch; reviewed LAND; gate passed 2026-12-23 on the rented machine (11 smokes, 20 Python modules)."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-small", "branch": "fix/bugfixing-batch2-b-1223@ab81e8e34c245337a736767e20f0ae52fc1b1657", "started": "2026-12-23T20:00:56Z"}
---

# FIX.1229 — Signal handlers made as lambdas in static functions: one owner node per connection, the rest forbidden (FIX.846 class)
## Goal and scope

Request: review of FIX.846 (old-bugs batch 17, 2026-12-17, storage ticket-analysis-1216/oldbugs-17-review.md): the same kind of handler remains in src/runtime/rooms/room_exits.gd (the hidden hatch's `found_it` lambda made in a static function, connected to DiscoveryPolicy.secrets_changed and dropped by a second lambda on hatch.tree_exiting).
Outcome: a connection to a long-lived signal made from a static function is held by a node that owns its lifetime (FIX.846's hand_settle.gd pattern: connect on enter, disconnect on exit); the remaining lambda-and-drop pairs in src/ are moved to it, and a check forbids a lambda connect inside a static func in src/. Excludes one-shot CONNECT_ONE_SHOT connections whose source dies with the target, if the census shows them safe.
Depends on: FIX.846 (lands first).
Constraints: AGENTS.md principle 1 (remove the class at its source; a test that forbids the old way).

Fact and owner: none (a code lifetime rule, not a player-visible fact).

## Acceptance

- A census of `connect(func` inside `static func` in src/ lists every case; each is held by an owner node or shown safe.
- A check (smoke or Python) fails on a new lambda connect inside a static func in src/.
- room_exits.gd's hatch handler uses the owner node; the hidden hatch still opens when the secret is found (existing secret-door smokes pass).
- No visible change.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-23

Census 2026-12-23 (independent review, by reading): 27 lambda connects in static funcs of src/. Two in room_exits.gd (the hidden hatch) were unsafe and are now the node FoundHatch. The other 25 are safe and listed in tests/test_static_lambda_connect.py: window_frame.gd 5, hud_style.gd 3, settings_window.gd 3, dialog_stack.gd, ui_scale.gd, editor_panel.gd 1 each (source is the captured control, its child or sibling, they die together); explorer_root.gd 5 (parts of the one explorer, built once); room_occupants_departure.gd 3 and later.gd 1 (weak references); collector_pill.gd 1 (the registry belongs to the HUD that holds the pill; the weakest); combat_group.gd 1 (both live as long as the app).

## Independent review 2026-12-23 · cf0d82c5c428 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: cf0d82c5c428
- verdict: land
- check: test_static_lambda_connect.py
- source: <storage>/topics/bugfixing-1223/review-small.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
