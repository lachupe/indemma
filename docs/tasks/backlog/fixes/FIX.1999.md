---
id: "FIX.1999"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Dense undergrowth and forested peak rooms draw real floor growth across the walking disc while keeping the player stand spot and walkable exit corridors clear"}
topic_plan: "self"
fast_check: "active_area_smoke"
deep_check: "landing gate and bake pictures of 112121, 112047"
implementers: ["AGY mapedits+fixes", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
user_word: {"quote": "1 \u2014 Keep ADR 0503 as-is: keep the walking disc clear and close FIX.1999 / address MAPEDIT.1162 only around the perimeter outside the disc.", "day": "2026-12-27", "source": "chat with user in session AGY mapedits+fixes (a9a91e17-df8f-46ad-abdc-539d15cf2989), 2026-12-27", "recorded_by": "a9a91e17-df8f-46ad-abdc-539d15cf2989"}
closed: "2026-12-27"
---

# FIX.1999 — A thicket, forest or forested peak reads open where the player stands: the walking disc keeps all growth ankle-high
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Rooms read as dense/impenetrable undergrowth (e.g. `112121`, `MAPEDIT.1162`) or forested peaks (e.g. `112047`, `MAPEDIT.1159`) draw real dense undergrowth, shrubs, or saplings across the walking disc instead of leaving the player spot bare and ankle-high.
- The immediate player standing spot and walkable exit corridors remain unobstructed, and light mode / frame budget rules are preserved.
- `tests/active_area_smoke.gd` covers the rule (fails before the fix, passes after).

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Note 2026-12-27

From the picture check of 2026-12-27: MAPEDIT.1162 (112121), MAPEDIT.1159 (112047) and MAPEDIT.1275 (14630). ActiveArea.allows() refuses trees in the walking disc and lets only pieces up to 0.3 high stand there, 35 percent of them; rooms named impenetrable or forested read open. A closer planting step for floor growth is untested: room dressing is baked (step 8t), so it shows only after a bake.

## Question for the user

- ADR 0503 keeps the walking disc clear of pieces over 0.3 and thins low pieces to 35%, which leaves rooms read as impenetrable undergrowth or forested peak (MAPEDIT.1162 room 112121, MAPEDIT.1159 room 112047) looking bare in the middle. Should we (1, recommended) add an ADR 0503 exception for under=whole / stand=deep rooms allowing unthinned knee-height (~0.45 m) floor undergrowth across the walking disc while keeping the immediate player stand spot and exit lanes clear (like ADR 0447 for standing grain), or (2) keep ADR 0503 strict and leave the walking disc sparse?

## Closed by the user, 2026-12-27

> 1 — Keep ADR 0503 as-is: keep the walking disc clear and close FIX.1999 / address MAPEDIT.1162 only around the perimeter outside the disc.

Source: chat with user in session AGY mapedits+fixes (a9a91e17-df8f-46ad-abdc-539d15cf2989), 2026-12-27. Recorded by a9a91e17-df8f-46ad-abdc-539d15cf2989.
