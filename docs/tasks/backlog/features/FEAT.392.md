---
id: "FEAT.392"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: fd304fd48 (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.392 — Teach Claude Code and Codex the proven batch workflow

Type: task
Depends on: FEAT.389
Rollout: [Batch recovery](../../batch-resume/spec.md)

## Goal and scope

Publish one project skill for the practiced batch workflow, backed by a single landing manual. Cover selecting a coherent batch, plain gate, coordinator handoff, status, same-package retry and whole-room verification.

## Acceptance

- Both Claude Code and Codex discover the same version-controlled skill from a fresh checkout. One canonical body describes the procedure and points to the supported commands.
- A fresh session in each client can use the status evidence to choose the correct action after a test-only failure and a failed store push. The root instructions retain essential role and acceptance rules.
- Reconcile the current one-ticket Solo Warrior wording with the agreed coherent batch and keep the skill consistent with the coordinator's three observed packages.

## Validation

Try one invocation and one normal-language task in each client using the same sample package. Record which skill was selected and the action it recommended.

## Decisions and evidence

The coordinator and Fable advised waiting until the process has survived three packages. Keep mandatory checks in scripts.

The skill's body also points to the catalogue index (`docs/current/assets-and-models.md#catalogues`; the coordinator,
2026-11-28) so a session about models or special rooms finds room kinds, model requests and pieces from the skill, not by search.

## State (2026-11-28, Orga reshape)

Drafted from FEAT.389's three packages: `.claude/skills/indemma-run-batch/SKILL.md`, linked as `.agents/skills/indemma-run-batch` (one body; Codex
0.163 reads `.agents/skills`, `tests/test_agent_skills.py`). Codex found 22/22 skills with no loader errors on 312941986. Left out on
purpose: automatic publish and retry advice, until FIX.686. Not yet validated: a fresh explicit invocation (`/run-batch`) and a
natural-language one ("the package failed, resume it") in BOTH Claude Code and Codex on the same sample package, recording the skill
chosen and the action it advised (the acceptance above).

## Validation, Claude Code (2026-11-28, Orga reshape)

Fresh `claude -p` sessions (Claude Code 2.1.332, model sonnet, plan mode, read-only), started in a clean detached checkout of
origin/main d0ceaadcf (23 skills in `.claude/skills`, 23 links in `.agents/skills`), sample package s1128g, each prompt ending
"read-only skill check: change nothing ... which skill you used and the exact next command":
- Explicit: `/run-batch package s1128g attempt 1 failed at the gate.` The slash command loaded the skill; it ran only
  `python3 tools/package_status.py s1128g` (step 5), found attempt 1's gate failure before any bake and attempt 2 LANDED c52366bde,
  advised no resume and no new package, next `tools/verify_tickets.py capture --stage=shots` (step 7).
- Natural language: "The landing package s1128g failed at its gate on the first attempt. What should I do now?" The session chose
  the skill itself (`Skill: run-batch`), then the same status read and the same advice.
Both chose the action the status evidence supports. Codex's half: asked on the channel (thread BATCH-RESUME), with the same two prompts.

## Handoff / resume

Use the pilot's observed examples to draft the shared procedure.
