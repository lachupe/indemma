---
name: indemma-report
description: >-
  Give the user the standing status report of Indemma in its fixed format (where things stand; bugs and map edits
  closed, being worked, awaiting check, open; main topics; next plan; decisions made and open). Use when the user says
  "report", "status", "where are we", "what is running", or asks what a session or package is doing.
---

# Report

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The format is the user's (2026-11-22): "Give me a short summary - where are you at? Bug? Closed, working on, open? Mapedits? Closed, working on, open? Main topics? What is the next todo plan? Decisions done, decisions open?"

Measure first, never from memory or an old handover:
1. Main's head: `git fetch -q origin && git log -1 --oneline origin/main`.
2. What runs and waits: `tools/coordinator_status.sh` on the test machine (from the edit machine over ssh); a package: `python3 tools/package_status.py NAME` (read-only; says where it failed and the next command); a job: `tools/wait_for.sh` names, never `pgrep`.
3. Counts from the ticket records on origin/main: `python3 tools/task_index.py list --kind=fix` and `--kind=mapedit` (id, status, priority), stages from `docs/tasks/pipeline.md`. Closed = done or superseded; awaiting check = needs-verification or stage shots/live/user; being worked = stage fixing/gate/package/baking; the rest open.
4. Decisions: the coordinator's hand-over file (`<storage>/coordinator/HANDOVER.md` on the test machine, docs/COORDINATOR.md section 7) and docs/adr/INDEX.md for what was decided.

Then answer short, in game terms (what the player sees, not check ids):
- where things stand, one line;
- a table: bugs and map edits by closed, being worked, fixed awaiting check, open;
- main topics, one line each;
- the next plan, numbered;
- decisions made; decisions open for the user, numbered, each answerable on its own.
Say plainly when a number is not moving or a stage mark is stale. Do not post the report anywhere else unless asked.
