---
id: "FIX.932"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.932 — found accept copies the run's header but not its facts: every later refresh rewrites found.json (found_tool_smoke red on main)
Area: the found tool (`bake/steps/found_tool.gd` accept ~:1086-1092, the refresh's header rule ~:386-404)
Depends on: none
Owner: unassigned
Branch / worktree: text/found-accept-facts (this record only)

## Goal and scope

`tests/found_tool_smoke.gd` "a refresh with nothing changed is done and leaves found.json byte for byte" is red on main (run 2026-12-05 on c4a9dccba) and on the keys915 branch. Cause (traced with a print, Bake reshaping, 2026-12-05): after `run` and `accept --all` the stored found.json holds NO `facts` section, while every run computes them (sky, masonry, ways, maze, aloft, chamber). `accept` copies the run's header into found.json (`found["found"] = next["found"]`) but not `next["facts"]`; so the next refresh finds rules and layers equal, facts different (stored null), and rewrites the file ("header brought up to date"), every time.
Fix at the source: the facts are the run's answers, like the header: accept takes `next["facts"]` with the header (one place where a run's file-wide answers are taken), so a refresh with nothing changed writes nothing; the smoke goes green as it stands.

## Acceptance

- `found_tool_smoke` green: a refresh right after run + accept leaves found.json byte for byte.
- A first run + accept writes the facts the run computed.

## Validation

tests/found_tool_smoke.gd; tools/quick_gate.sh.

## Decisions and evidence

- Found while gating keys915 (FIX.915); shared with main, so not a blocker there (coordinator).

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: take next["facts"] in accept beside the header; run the smoke
Blockers / unverified: none
