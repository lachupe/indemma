---
id: "FIX.932"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-05"
---

# FIX.932 — found accept copies the run's header but not its facts: every later refresh rewrites found.json (found_tool_smoke red on main)
Area: the found tool (`tools/found_gd/steps/found_tool.gd` accept ~:1086-1092, the refresh's header rule ~:386-404)
Depends on: none
Owner: unassigned
Branch / worktree: text/found-accept-facts (this record only)

## Goal and scope

`tests/found_tool_smoke.gd` "a refresh with nothing changed is done and leaves found.json byte for byte" is red on main (run 2026-12-05 on c4a9dccba) and on the keys915 branch. Cause (traced with a print, Bake reshaping, 2026-12-05): after `run` and `accept --all` found.json holds no `facts`, and the next refresh, finding the run's facts, writes them. That is right: FIX.816 (2026-12-03) made a run with nothing to review write the rules' facts, and an accept writes only what the review accepts (the smoke's own check "no fact the review cannot accept"). The smoke's byte-for-byte refresh check (2026-12-01) predates FIX.816 and expected the FIRST refresh after an accept to change nothing.
Fixed in the test, not the tool (fix/found-per-entry d9b18818): the smoke runs one refresh (the facts come in) and checks that a second one leaves found.json byte for byte. An earlier draft of this record proposed copying the facts on accept; that contradicts FIX.816's design and the smoke's check, and was dropped.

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
Implemented: the smoke's check (fix/found-per-entry d9b18818)
Validation: tests/found_tool_smoke.gd ok (131 checks), 2026-12-05
Next action: none
Blockers / unverified: none
