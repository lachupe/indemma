---
id: "FIX.2308"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "Captures at 100528 and two more caves, before and after: from inside looking out, from the mouth and from the raised camera, the land outside the way out has no square or straight outline and resembles the land there"}
worker_size: "medium"
topic_plan: "self"
fast_check: "python3 tools/godot_slot.sh tests/way_land_smoke.gd"
deep_check: "captures by the ticket's script after the bake"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "ac0fd947d9b6 2027-01-01"
landed_work: "e86bed2c3f62"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "0c54885bb3", "verdict": "land", "source": "<storage>/topics/bugfixing-1230/review-354.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "ac0fd947d9b6 2027-01-01"}
stage: "live"
stage_note: "Missing to close: a review of what landed (1 commit(s) with changes after the judged 0c54885bb3); a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 planned: scenario \u00b7 Captures at 100528 and two more caves, before and after: from inside looking out, from the mouth and from the raised camera, the land outside the way out has no square or straight outline and resembles the land there"
---

# FIX.2308 — A cave's way out opens on flat plain squares, not on the real land round its mouth
## Goal and scope

Request: the user, 2026-12-28, on cave 100528 (FIX.2176): "yes, improve terrain. Also squares are not so nice".
Outcome: round a cave's mouth the player sees the land that really lies there, baked, in place of a flat plain square.
Depends on: FIX.2176 (the view from above, no bake)
Constraints: needs a bake. The user on the look out of an exit: "Keep today's sky and flat plain at the exits, only with the right light and weather": ask before the look out changes

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 100528 and two more caves with a way out, no flat square shows round the rock.
- The spaces and squares concerned are counted (321 way-out squares in 286 all-rock spaces, 2026-12-29).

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

## Note 2026-12-31

31 Dec, D6: InstanceSurround draws flat ground coloured by front_land(), no baked heights or ground kinds. Proposal: take them from the world land round the front room; ask the user first (flat plain at exits). Not built.

## Note 2026-12-31

The user, 31 Dec, asked: 'Should I build that trial, with the real land outside the exits of three caves?' Answer verbatim: 'Yes. I would be happy even with just non square piece of "land" outside resembling the terrain outside. But see what you can achieve'. So the look out of an exit may change (this answers the constraint 'ask before the look out changes'); the least that satisfies: a piece of land that is not square and resembles the terrain outside; the aim: the real land. Trial on three caves, pictures to the user before anything lands.

## Independent review 2026-12-31 · 06518f670e · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 06518f670e
- verdict: hold
- check: way_land_smoke
- source: <storage>/topics/bugfixing-1230/review-349.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 9c9bb6c1b1 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 9c9bb6c1b1
- verdict: land
- check: way_land_smoke
- source: <storage>/topics/bugfixing-1230/review-352.md
- held_by: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

2026-12-31, the user, on the before/after sheet of four exits (forest, mountain, two water; branch @ 0c54885bb3): "Yeah this is already much better, land it". They were told of what is still weak: no trees, the mountain like a pale lawn, pale water, black rock with ragged holes under the sill at the water exits. This replaces the earlier "keep today's flat plain at the exits". Rock and trees are a second step in their own ticket.

## Independent review 2026-12-31 · 0c54885bb3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 0c54885bb3
- verdict: land
- source: <storage>/topics/bugfixing-1230/review-354.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
