---
id: "FIX.1769"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Cave openings: FIX.1796 + FIX.1769"
verification: {"scenario": "Counted over the whole map: the cave shell's rock stands across no doorway of a built room; hall 96469 east reads open"}
topic_plan: "self"
fast_check: "test_cave_shell"
deep_check: "eye-height picture of 96469 east after the bake"
review: {"reviewer": "indemma-reviewer a5a83d691ba251b06", "model": "opus", "day": "2026-12-26", "sha": "6db5f383fb2c", "verdict": "land", "check": ["test_cave_shell_shipped.py", "test_cave_shell.py"], "source": "storage/bugfix-1226/1769-review.md", "topic": {}, "recorded_by": "97f8905a-8b74-4ed8-ab46-f626f9a9d957"}
implementers: ["97f8905a-8b74-4ed8-ab46-f626f9a9d957", "Bugfixing laptop", "Cave openings: FIX.1796 + FIX.1769"]
stage: "handed-over"
branch: "claude/fix-1796-1769-cave-openings-7ee385@6db5f383fb2c2841262d0d05ea7b8a03afadec47"
worktree: "me-1466-cottage-d16270"
stage_note: "reviewed LAND, gate passed; needs the cave shell bake"
assignment: {"session": "97f8905a-8b74-4ed8-ab46-f626f9a9d957", "name": "Cave openings: FIX.1796 + FIX.1769", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "me-1466-cottage-d16270", "branch": "claude/fix-1796-1769-cave-openings-7ee385@6db5f383fb2c2841262d0d05ea7b8a03afadec47", "started": "2026-12-26T09:52:20Z"}
---

# FIX.1769 — Hall 96469 looking east: a low band of rock stands across the opening to the cave
## Goal and scope

Request: Bugfixing lead, 2026-12-26, seen at eye height on main d8e79d7a0e.
Outcome: Hall 96469 looking east shows no band of rock across the opening, or the band is shown to be right.
Depends on: none
Constraints: root cause over the whole map, no clamp or special case.

Fact and owner: cave shell geometry, bake/cave_shell/

## Acceptance

- The cause is named from the map and the baked rows; no rock or floor of the shell stands across an opening unless the map says so.
- A rule test is red before and green after, counted over the whole map.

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

## Decisions and evidence

2026-12-26, Bugfixing, seen at eye height on main d8e79d7a0e (picture /home/aza/mume/storage/rented/results/main-1226-024312-726413/pics/e96469_90.png). Rock fills the lower third of the opening, with a ceiling directly above it. First check from the map whether that side is an exit one can walk, and the floor heights of both rooms; cause not known.

## Independent review 2026-12-26 · 6db5f383fb2c · indemma-reviewer a5a83d691ba251b06

- reviewer: indemma-reviewer a5a83d691ba251b06
- model: opus
- day: 2026-12-26
- sha: 6db5f383fb2c
- verdict: land
- check: test_cave_shell_shipped.py, test_cave_shell.py
- source: storage/bugfix-1226/1769-review.md
- recorded_by: 97f8905a-8b74-4ed8-ab46-f626f9a9d957
