---
id: "FEAT.70"
kind: "feature"
status: "done"
priority: "P3"
area: "geometry/readings"
legacy_id: "FEAT.70"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.70 — Finish the sides readings (groups B, C, the rest) - TOKEN HEAVY

**TOKEN HEAVY: about 2,000 Sonnet tokens a room, ~165,000 a batch of 80, ~1.2% of a 5-hour slot a batch.**
Parked by the user 2026-10-20 ("Park group B, C and all the rest for now. We will first work with what we already
have"). Do not start without the user's word, and pace it to the 5-hour slot.

## Goal and scope

Read the outdoor rooms still without a sides reading (sd-2, `data/world/readings/sides_prompt.md`) so the feature
catalogue (`data/world/features.json.gz`) covers them too. What is left (2026-10-20, after A1, A2 and steps two and three):

| part | rooms | tokens (Sonnet) | what it adds |
|---|---|---|---|
| step four: neighbours of step three's findings | 49 | ~0.1 M | firms up the last cliffs and clefts |
| B: dressing words, other reading hints, danger | 3,169 | ~6.5 M | mostly dressing (boulders, thickets, ruins) |
| C: only a height number or a way up/down | 2,307 | ~4.7 M | weakest reason (up/down yield 64%) |
| no reason at all (outdoor) | ~13,900 | ~28 M | the pilot's control found something in 15% |

Owned paths: `tools/reading_targets.py` (groups, `--group`), `tools/room_reading.py prepare --sides`,
`data/world/readings/sides/`, `data/world/features.json.gz`, `data/world/reading_targets.json`.

## Acceptance

- Each part read, `room_reading.py check` clean, stored, catalogue and targets rebuilt and pushed.
- After each part, its own step two (`--reasons near_finding --unread`) read until it converges.

## Validation

`python3 -m unittest tests.test_room_reading`; `tools/sides_findings.py --step1=<part keys>` for how the neighbours
back the findings. No Godot check: data only.

## Decisions and evidence

- Groups, batches and results: [reading-groups-2026-10-20.md](../../archive/height-field/reading-groups-2026-10-20.md);
  the pilot and Haiku vs Sonnet: [sides-pilot-2026-10-20.md](../../archive/height-field/sides-pilot-2026-10-20.md).
- Sonnet stays the reader (Haiku misses faces). Haiku could do B (dressing only) if the saving matters; it needs
  `allow_large` for its Read.
- At most 20 readers at once (the session's subagent cap); prompt per batch as in `tools/room_reading_workflow.js`.

## Handoff / resume

Updated: 2026-10-20 (Europe)
Commit: 47fc11e88 on terrain/feature-catalogue (10,094 rooms read)
Implemented: A1, A2, step two and three read; B, C, the rest parked.
Validation: all stored lines kept by the check; neighbours back 71% of edge findings, 3 of 1,423 contradicted.
Next action: none until the user un-parks it; then `reading_targets.py --unread --group B --keys-out=K`.
Blockers / unverified: the user's word; token budget.
Proposed TODO / changelog text: "FEAT.70 parked: finish the sides readings (B 3,169, C 2,307, ~13,900 reasonless rooms) — TOKEN HEAVY, ~40 M tokens in all."

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
