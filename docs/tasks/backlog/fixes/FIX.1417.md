---
id: "FIX.1417"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "distance of the 31 framed ways from their path before and after"}
topic_plan: "self"
fast_check: "a rule test of crossing_shift"
deep_check: "landing gate"
worker_size: "medium"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "98eadd96-ad25-5797-8023-ee0843e66119", "Bug fix tickets", "Tickets Verification"]
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "c8c5cb231a", "verdict": "land", "check": ["test_crossing_framed.py"], "remaining": "acceptance 2 (sides not facing), the 31-way distance before/after and the hand portals, after bake", "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1417 — 31 framed ways stand well off their path: crossing_shift() ignores the frames of the two rooms
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `crossing_shift()` measures both rooms in one frame, so a way between two frames stands on its path.
- Exits on sides that do not face each other are settled by a stated rule, not left up to 8 m off.
- The five portals set by hand stay where they are.

List and causes: `<storage>/topics/feat-633/review-43/claude-1221/review-goal1-r2.md`, point 5 of the third pass, 22 December 2026.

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

## Note 2026-12-24

Measured exactly on the baked data 2026-12-24: 74 of 2686 framed ways stand off their path, 31 of them by more than half the opening, the ticket's 31. Decision (Bugfixing): the frame goes to the crossing the walk uses, through the same crossing_shift; no layout field, no GDScript. Left as they are: 4815/4816, 4598/4599 and 123175/123176, whose sides do not face each other (joining them needs a new piece of ground).

## Note 2026-12-24

The decision of earlier today does not hold: the review (storage/topics/bugfixing-1223/review-1417.md) found that only the window field moves while the drawn arch, the kit gap and the place front stay in the middle. fix/1417-framed-ways-on-path-b-1224 is dropped. Now tried: the walk does not wander where the way is a portal or joins two frames.

## Note 2026-12-24

Stopped 2026-12-24, nothing landed. What a player can see is ten ways, where a road or trail passes beside its gate or arch: Moria kit gates 37236/37237 (1.77 m), 37273/37274 (1.75), 37314/37315 (1.71), 37272/37273 (1.26), 37938/104257 (0.66), 37227/37228 (0.43); 115477/115478 (1.31); arches 11329/11330 (1.34), 115170/115176 (0.54), 3425/4590 (0.53). The other 64 of the 74 carry no road, so no path is painted and the figure walks straight. Tried and dropped: moving the window alone (the drawn arch stays), no wander at portals (none of them has a road; patch storage/topics/bugfixing-1223/1417-c.patch). What a cure needs: the walk held in the middle for a framed way with a road, from one fact both crossing_shift copies read at walk time (a per-side layout field written from way_reading and the kit gate's rule). Findings: b6-1417-findings.md, review-1417.md in the same folder.

## Note 2026-12-24

Looked again 2026-12-24 (fix/1417-refix-1224 at 95d38da78b), no code changed. The drawn frame's one owner is way_sides.frame_of (step 3, side_row): own town gate none, else gate tower, kit gate, arch, palisade towers, portal. Both walk readers need it: geometry.crossing_shift runs in 3r (side_records) and 8 (ground_model), rect_index.gd at run time. 3r reads no edge piece (transform_rooms.INPUTS) and the layout step reads none (bake/layout_py/land_input.py: the layout asks no door), so the cure is a step change, not one field: 3r and 8 take side_row as a new input, 8 writes a per-side framed field into the baked layout (baked_layout.py, space_doors.gd), both crossing_shift copies hold the middle on it; 3r and 8 wake. The smaller route, the layout step (3l) reading arch words itself, would be a second copy of the frame rule and by the findings' list misses 115477/115478 (kit gate only). Open: take the step change (recommended, worker-size medium, needs tests and a bake to prove) or leave the ten ways.

## Note 2026-12-24

Step change done as the parent decided, fix/1417-refix-1224 @ e56788ee2e (pushed, not gated, not handed over). Steps 3r and 8 read step 3's side_row; a row whose frame.kind is not none marks its faces' sides (edge_pieces.framed_sides); 8 writes layout/framed_sides; geometry.crossing_shift and RectIndex.crossing_shift give 0 there; frame_of stays the one rule. New fact way.framed_side, tests/test_crossing_framed.py, a roads_smoke check. All framed ways hold the middle, with or without a road. Unrun: every test, Godot, imports, gate, rehearsal, bake, screenshots; only a Python syntax parse, facts table and step_contract ran. The bake wakes 3r and 8 and what reads their changed outputs; expected to change: rooms along of the framed ways (74 measured earlier, 31 by more than half the opening) and layout/framed_sides; step 3's edges stay equal. Not done: acceptance 2 (4815/4816, 4598/4599, 123175/123176: sides that do not face each other). Look after a bake: 37236-37237, 37273-37274, 37314-37315 (Moria road beside its gate), 115477-115478, 11329-11330.

## Independent review 2026-12-25 · c8c5cb231a · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: c8c5cb231a
- verdict: land
- check: test_crossing_framed.py
- remaining: acceptance 2 (sides not facing), the 31-way distance before/after and the hand portals, after bake
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
