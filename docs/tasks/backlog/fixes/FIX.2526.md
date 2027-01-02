---
id: "FIX.2526"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
implementers: ["Antigravity worker 5724e939"]
landed: "3c6f2b652e24 2027-01-02"
review: {"reviewer": "Bugfixing main session, review 420 (did not build it)", "model": "opus", "day": "2027-01-01", "sha": "ca7e58dc44", "verdict": "land", "check": ["test_worktree_sweep.py"], "source": "storage/topics/bugfixing-1230/review-392-397.md, Review 420", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "3c6f2b652e24 2027-01-02"}
closed: "2027-01-02"
---

# FIX.2526 — The worktree sweep removed a worktree whose branch was not on main, with git-ignored models in it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Note 2027-01-01

1 Jan 2027: .git/swept-worktrees.log line 384 names branch fix/client-bundle-c-0101 @ 0d1589fb25, removed some time after its last commit (14:29 that day). That commit is no ancestor of origin/main 0821cb0411, and a merge of it changes 34 files and conflicts in two places, so adds_nothing() in tools/worktree_sweep.py says today that it must stay. Not known: which call removed it, and against which --base (a sweep with another base than main, or a line written by hand, would explain it). The folder also held three git-ignored models (assets/props/own-rock) that existed nowhere in git; user_files() looks only at the folders in USER_FILES and would not have named them. Nothing was lost: copies lie in storage and in keep/own-rock-FIX.1983. Wanted: a worktree with an unlanded branch is never removed whatever the base, and ignored asset files that no store pack holds keep it.

## Note 2027-01-01

Found (1 Jan): land.sh's sweep at 20:42 removed nothing; the line was written at 20:47:07 in a batch that also names detached worktrees, which tools/worktree_sweep.py never touches, so it was a clean-up by hand outside the tool. Who ran it is not known yet.

## Independent review 2027-01-01 · ca7e58dc44 · Bugfixing main session, review 420 (did not build it)

- reviewer: Bugfixing main session, review 420 (did not build it)
- model: opus
- day: 2027-01-01
- sha: ca7e58dc44
- verdict: land
- check: test_worktree_sweep.py
- source: storage/topics/bugfixing-1230/review-392-397.md, Review 420
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
