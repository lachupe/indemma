---
id: "FIX.1744"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "fix-1744"
verification: {"test": "When a teacher answers in the current room under a different name than keeper, GuildWindow shows that teacher's table; after moving to another room with no teacher, GuildWindow still shows 'No teacher answered here'."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/trade_windows_smoke.gd"
deep_check: "Live stand-in guild test opening guild with a keeper name differing from MUME's prac teacher name, then moving rooms"
track: "Testing track"
implementers: ["Testing track", "fix-1744", "indemma-fixer subagent de0553c1"]
review: {"reviewer": "indemma-reviewer subagent 23621988", "day": "2026-12-25", "sha": "fc3d08ad44ec", "verdict": "land", "check": ["trade_windows_smoke"], "source": "subagent 23621988-3d5f-42ad-b63e-9fd1a51a4ce8", "topic": {}, "recorded_by": "unregistered"}
stage: "baking"
branch: "fix/1744-guild-keeper-match"
worktree: "mume3d-fix-1744"
stage_note: "package nl1845"
assignment: {"session": "fix-1744", "name": "fix-1744", "machine": "archalpha", "worktree": "mume3d-fix-1744", "branch": "fix/1744-guild-keeper-match", "started": "2026-12-25T17:00:48Z"}
---

# FIX.1744 — Guild window shows 'No teacher answered here' when keeper description does not match MUME's prac teacher name
## Goal and scope

Request: Caught during live stand-in guild test (`20261225-175650-guild-live`) immediately after FIX.1731 landed.
Outcome: Restore fallback to `state.last_teacher` in `GuildWindow.matching_teacher()` so a teacher who answered in the current room is shown even when the clicked keeper's room description (e.g. "a tall elven warrior") does not substring-match MUME's `prac` teacher name (e.g. "Glorfindel"). Room-change clearing in `TradeState.reset_guild()` (`entered()` and `TradeWindows.open_guild()`) already guarantees `state.teachers` only holds teachers from the current room, so moving to a room with no teacher still shows "No teacher answered here".
Depends on: FIX.1731
Constraints: Moving from a guild room to a non-guild room must still clear stale teachers and show "No teacher answered here"; multi-teacher tabs in the same room must keep working. No comments in changed code.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Opening the guild window in a guild room with a `keeper` name that does not match MUME's `prac` teacher name (e.g. `"a tall elven warrior"` vs `"Glorfindel"`) shows the answering teacher's table and rows once `MMapper.Guild.Teacher` arrives.
- Moving to another room where no teacher answers still clears `state.teachers` and shows `"No teacher answered here"` (FIX.1731).

## Validation

- `tests/trade_windows_smoke.gd`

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

## Independent review 2026-12-25 · fc3d08ad44ec · indemma-reviewer subagent 23621988

- reviewer: indemma-reviewer subagent 23621988
- day: 2026-12-25
- sha: fc3d08ad44ec
- verdict: land
- check: trade_windows_smoke
- source: subagent 23621988-3d5f-42ad-b63e-9fd1a51a4ce8
- recorded_by: unregistered
