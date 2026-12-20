---
id: "FEAT.277"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Caves"
stage: "handed-over"
branch: "feat/missing-scenery-277"
worktree: "mume3d"
stage_note: "Pushed 5e38e20ed0. Gate passed 15 Python modules, 6 focused tests, three card probes, independent LAND and handover check passed. Report in storage/terrain-811-277-20261220/report.md. Tools only. Respect gate freeze."
assignment: {"session": "01a292b2-0eca-72e1-9cbb-d44fd12c82a0", "name": "Caves", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/missing-scenery-277", "started": "2026-12-20T20:41:36Z"}
---

# FEAT.277 — S6 Missing-lines census: rank the nouns in the rooms' Missing lines to choose the next rules and models by count

## Goal and scope

S6 Missing-lines census (report). Rank the nouns in the Missing: lines across all rooms (river, cliff, pier pillars, railing, carved rocks, ...) so the next rules and models are chosen by count, not by report. Output: a ranked report file in docs/ or storage, no behaviour change.

## Acceptance

- A reproducible report listing each Missing noun with its room count and example room ids, top 50.

## Validation

Run the tool; check the top nouns against 12742, 13289, 99150 known cases.

## Decisions and evidence

First inputs: 12742 (carved rocks, ruined city above), 13289 (iron railing, cliff south, cliff top, slope north) (MAPEDIT.581). Source: HANDOVER-2026-11-13, S6.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: find where the Missing lines are computed and write the census
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main

## Landed scenery census tooling

Missing scenery tool and tests 5e38e20ed0 landed on main d21ea5f120. Root only. The wider scenery work stays open.
