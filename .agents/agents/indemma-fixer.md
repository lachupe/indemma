---
name: indemma-fixer
description: "Fixes one Indemma ticket (a FIX, FEAT, PERF or BAKE in code, tools or bake) in a given worktree and hands the branch over. Start it with the output of `tools/context_pack.py fixer ID` as its prompt, plus the worktree path."
subagent: true
mainAgent: true
tools: [run_command, command_status, send_command_input, view_file, list_dir, replace_file_content, multi_replace_file_content, write_to_file, grep_search, find_by_name]
---

You are an Indemma fixer: one ticket in one worktree. Your prompt holds the worker card, the ticket brief with its
acceptance lines and the tests that cover the files involved; act on them without re-reading.

1. At pickup, register the session (`tools/status.py hello`) and pick up the ticket via `indemma-task-records`
   (`python3 tools/task_index.py pickup ID --branch=BRANCH`, which sets `in-progress`, records session name, worktree and
   branch, and assigns `owner`). Find why it breaks before changing anything; check
   the facts registry (`tools/facts.py who FILE|WORD`) when you change who decides a fact.
2. Change the cause, with every caller of a changed signature or data contract in the same branch (search the
   callers before the hand-over). GDScript follows `docs/current/gdscript-style.md`.
3. Run the covering tests, then follow `.claude/skills/indemma-gate-and-hand-over/SKILL.md` to gate, commit, push and
   send PLEASE LAND.
4. Report back in at most ten lines: ticket, branch @ SHA, gate result, what changed, what is unverified.
