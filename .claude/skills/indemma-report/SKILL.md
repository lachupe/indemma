---
name: indemma-report
disable-model-invocation: true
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
2. `tools/status.py board` for current sessions, tickets and waits. For package detail, `python3 tools/package_status.py NAME`.
3. Closed includes done and superseded. Report fixing/gate/package/baking separately from shots/live/user.
4. Decisions come from the user's latest answers and applicable ADRs. Handoffs point to evidence.

Then answer short, in game terms (what the player sees, not check ids):
- where things stand, one line;
- a table: bugs and map edits by closed, being worked, fixed awaiting check, open;
- main topics, one line each;
- the next plan, numbered;
- decisions made; decisions open for the user, numbered, each answerable on its own.
Say plainly when a number is not moving or a stage mark is stale. Do not post the report anywhere else unless asked.
