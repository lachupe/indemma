---
id: "FIX.1623"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "small"
requests: ["MAPEDIT.1444"]
verification: {"visual": "In vineyard 101335 seen from 34 m the gable windows keep their pointed arch"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "tests/test_house_parts.py; tests/house_parts_smoke.gd"
deep_check: "Pictures of 101335 from 16 m and 34 m"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "afbac0373291 2026-12-25"
landed_work: "103a4ca85370"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1623 — Elven gable windows turn into plain grey boards from a short distance
## Goal and scope

Request: Elven gable windows turn into plain grey boards from a short distance (vineyard 101335; user, review of 2026-12-23).
Outcome: the gable light keeps its window frame and pane as a far form, so the pointed arch and dark opening stay seen from 34 m. Other far forms stay as they are.
Depends on: none
Constraints: far forms stay cheap (outward faces only); no archway.

Fact and owner: house parts levels (tools/facts.py who house_kit_parts.gd)

## Acceptance

- In vineyard room 101335, seen from 34 m, the upper gable windows of the middle house keep their pointed arch and dark opening.
- The near and middle forms of every other part are unchanged.

## Validation

tests/test_house_parts.py (a gable light keeps its window at the far level); tests/house_parts_smoke.gd; pictures of 101335 from 16 m and 34 m on the rented machine.

Capture rooms: 101335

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

## Cause

tools/house_lab/block_roof.py places each gable_light as a plain box of trim wood. Near by, HouseKitParts draws the model elven/gable-light in its place (data/house_kit/parts.json, gable_light); at the far level house_kit_crown.gd draws the plan's box again, which has neither arch nor dark opening. Read from the code and from pictures of MAPEDIT.1444, not measured in the game. On main since 335c12be21 (2026-12-22, FEAT.633), so older than MAPEDIT.1444. A cure would be a flat far form with the arch and a dark pane, not a longer reach of the full model.

## Note 2026-12-25

Cure is on branch feat/rivendell-one-look-1224 @ b29c93e723 (carried with FEAT.748, lands with it); kit_stair_smoke, ceilings_smoke, house_parts_smoke and far_ways_smoke are run on the rented machine on that tip

## Note 2026-12-25

Tip of feat/rivendell-one-look-1224 is 1484d40829 (supersedes b29c93e723); rented tests 11 of 11 passed there: structure_dial, elven_roof, wall_kits, side_draw, town_sides, architecture, scripts_compile, kit_stair, ceilings, house_parts, far_ways

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
