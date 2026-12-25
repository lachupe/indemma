---
id: "FEAT.277"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
