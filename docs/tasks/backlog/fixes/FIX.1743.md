---
id: "FIX.1743"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Testing track"
verification: {"test": "ConsolePanel.write() handles backspace (char(8)) by erasing the previous visible character on the pending line instead of accumulating literal \\b and spinner characters in the Log."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/console_lines_smoke.gd"
deep_check: "No extra deep check beyond console_lines_smoke and ansi_strip_smoke"
track: "Testing track"
implementers: ["Testing track"]
stage: "in-progress"
branch: "fix/1743-log-backspace"
worktree: "mume3d-fix-1743"
assignment: {"session": "Testing track", "name": "Testing track", "machine": "archalpha", "worktree": "mume3d-fix-1743", "branch": "fix/1743-log-backspace", "started": "2026-12-25T15:45:45Z"}
---

# FIX.1743 — Backspace (\b) in MUME terminal output (casting spinner) is kept verbatim in the Log
## Goal and scope

Request: Surfaced during first timed `.mov` replay trial (2026-12-25); user: "File and fix".
Outcome: Apply backspace (`\b`, `char(8)`) in `ConsolePanel.write()` so MUME's casting spinner (`-\b`, `\\\b`, `|\b`, `/\b`) and any other `\b` erase the preceding visible character on `_pending` (preserving BBCode tags such as `[color=...]` and `[lb]`) instead of accumulating literal `\b` and repeated spinner characters in the Log. Also ensure `AnsiText.plain()` / `scrub()` does not leak raw `\b` into non-terminal labels.
Depends on: none
Constraints: Keep `console_panel.gd` spinner `go_ahead` non-commit behaviour (`not body.ends_with(char(8))`), BBCode escaping (`[lb]`), and colour state across chunks intact. No comments in changed code.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Feeding MUME's casting spinner (`-\b`, `\\\b`, `|\b`, `/\b` with `go_ahead = true` followed by `\n`) into `ConsolePanel.write()` leaves no `\b` characters and no accumulated `-\|/` string in the Log.
- Feeding `abc\bd\n` (including inside ANSI colour sequences or after `[lb]`) produces `abd` with valid BBCode and no `\b`.
- `AnsiText.plain()` on text containing `\b` contains no `\b`.

## Validation

- `tests/console_lines_smoke.gd`
- `tests/ansi_strip_smoke.gd`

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
