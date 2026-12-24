---
id: "FEAT.765"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "no menu line, key, window or command opens an editor"}
topic_plan: "self"
fast_check: "architecture_smoke, scripts_compile_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh Opus reviewer, 24 Dec", "day": "2026-12-24", "sha": "972509fa1b39", "verdict": "land", "check": ["client_verbs_smoke"], "source": "storage/topics/bugfixing-1223/review-765.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet fixer, Bug fix tickets"]
stage: "handed-over"
branch: "feat/765-retire-prop-editor-1224@972509fa1b39a4d395bb989a80840ed80eb77eb2"
worktree: "mume3d-bf-765"
stage_note: "Review LAND, 10 of 10 smokes, landing gate passed, no bake."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-765", "branch": "feat/765-retire-prop-editor-1224@972509fa1b39a4d395bb989a80840ed80eb77eb2", "started": "2026-12-24T19:02:52Z"}
---

# FEAT.765 — Retire the prop editor and remove all its tests
## Goal and scope

Request: the user, 2026-12-24, asked "may I retire the prop editor?": "Retire, remove all of its testa" [tests]. It takes back "Keep the props editor, retire geometry editor" (2026-11-29).
Outcome: the game has no prop editor: its window, menu lines, key, command, saving, recovery and undo code are gone, with every test, tool part and document that serves only it. Props and room spots already placed by hand stay on the map as they are; hand changes come through specs (tools/place_by_hand.py).
Depends on: none; closes FIX.1433 and FIX.1658 (its save faults) without landing them
Constraints: no visible change of the world; reading the hand layers stays; no saved overlay file of a player is deleted; the blocking-call and size lists only shrink.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No menu line, key, window or command opens an editor, with the developer switch on or off.
- No class, test, allowlist row, fact row or document names the prop editor except history and decisions.
- The hand-placed props drawn before are drawn after: same layer content, shown by a test that stays.
- A decision record says that it is retired, and why.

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

## Independent review 2026-12-24 · 972509fa1b39 · fresh Opus reviewer, 24 Dec

- reviewer: fresh Opus reviewer, 24 Dec
- day: 2026-12-24
- sha: 972509fa1b39
- verdict: land
- check: client_verbs_smoke
- source: storage/topics/bugfixing-1223/review-765.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
