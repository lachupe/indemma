---
id: "FIX.1845"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_water_bake.py"}
topic_plan: "self"
fast_check: "tests/test_water_bake.py"
deep_check: "whole-map count of low banks before and after"
track: "Bugfixing"
landed: "5ed23b78cad7 2027-01-01"
landed_work: "dbb70b0db303"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing laptop", "a7ee910a-777f-44de-a4ca-93f747924e99"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Gemini Neon", "day": "2026-12-31", "sha": "dbb70b0db3", "verdict": "land", "check": ["test_river_valley.py"], "remaining": "Walks over 4.6 and the low-rooms list are to be counted after the bake (review 370).", "source": "<storage>/topics/bugfixing-1230/reviews/review-370.md", "landed": "5ed23b78cad7 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.1845 — Plain 118814 lies 8 under the stream 118771 that shares its side
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: FIX.1895 (the build of the stream at 118814 needs its flow direction); the 5h passes wait for joint 1225k to land.
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A written rule says what counts as a low bank; the whole map is counted by it, before and after.
- The step that puts plain 118814 under stream 118771 is named and cured at its source.
- 110755 south, 16335 west and 8552 east are cured or their cause is named; 16454 north and 16464 east are settled either way.
- A rule test is red before and green after.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: test_water_bake.py.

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

## Findings from FIX.1789

Found 2026-12-26 by the laptop session on FIX.1789, from the kept bake. Water room 118771 (level 25.19) stands 7.7 over the ground north of it, plain 118814 (17.16, "by a stream"), with rapids to the west. The two share a side; bank_levels() refuses the drop because it is over BANK_DROP_MOST, so either the plain floor or the place of the fall is wrong. Cause of the floor NOT established. Done when: the step that sets it is named, and 118814 stands at its stream or the fall stands where the words put it. Table: laptop storage/bugfix-1226/1789-findings.md.

## Correction 2026-12-26

The review of FIX.1789 found more banks of this look. Faults: 110755 south (level 49.09, ground behind about 43.7-44.4, dry room 110746 at 44.84 directly south, whose words put it far above the river); 16335 west and 8552 east (first called by design, wrongly). To establish: 16454 north, 16464 east. The first count of 18 read only the centre line of a side and is NOT settled: a strip scan gives 38 sides. First step of this ticket: write the rule for what counts as a low bank, then count again; split off any group with another cause.

## 5h passes, 2026-12-26 (build once 1225k has landed)

Single-window 5h solves from the kept inputs; four windows reproduce the kept 5h heights exactly. The first water let-down leaves every traced bank right; 30 pairs are broken by three later passes (32 of 36 traced: also 118814, let down by the full water_drop 8.0 and needs 9.4, the user's decision; and 119475, not a bank case). 1) story_enforce (bake/land/story.py), 13: 118635 13716 14003 14063 14066 14067 14068 14069 14678 14679 14946 20485 98040. It lowers the dry room and the water is not let down again. Cure: story_enforce never lowers a dry room under the water it banks (bound min(its height on entry, the water), relation water_rules.bank_rooms). 2) The area solve (bake/land/area_solve.py), 9: 7177 7457 7475 7631 7663 7740 8204 8214 9161. It starts again from the heights before the water was let down. Cure: it starts from the heights after the let-down. 3) The canyon pass (landform_field.sink_canyons / room_canyons), 8: 110789 16276 16280 16282 16427 16449 22420 7655. It puts the water back over the dry room (22420: the dry room is sunk). Cure: the pass keeps the bank relation in its clamps. That room_canyons' least also holds water members over water beside them is read, not proven. Further case: 15666 west (from FIX.1788's list): 100982 stands 1.93 under the water, made in the plane solve.

## Target for the stream of 118771, 2026-12-26 (build with the 5h passes, once 1225k has landed)

Decision (ADR 0033, the user): "If we only raise the banks, we will get aqueduct style rooms surrounding rivers. Rivers must be dropped, where they overflow." So plain 118814 stays and the stream comes down. Target, falling all the way in the order the words give: 118771 no higher than 118814's floor (17.16 final, 16.38 after 5h), the drop taken on the reach above and in 118771's rocky rapids ('the waters run much more rapidly'), no fall that no words name. Expected levels, a check for the build and not hand heights: 118770 about 20.5 (now 27.59), 118771 17.1 (25.19), 118772 17.05 (22.80), 118797 17.05, 118795 17.0, 118794 17.0 (22.98), 118798 16.9 (18.19), 118819 16.8 (17.88), 118820 16.75 (17.88), 118787 16.64 and below unchanged. To judge at build time: 118770 has 118762 (31.41) as its bank to the south, so the drop leaves a deep side there. If 118814 stands at 16.38, then 118771 to 118787 come down to that too. Needs a flow direction for this stream: no FLOW fact touches it (FIX.1895).

## Review of the part, 2026-12-26

Branch claude/fix-1845-1842-river-banks-fed486 @ 30a827fde6 holds only this ticket's counter (tools/low_banks.py); the reviewer found it does no harm and gave no verdict for this ticket: there is no fix here yet. The 5h passes wait for 1225k and FIX.1895.

## Released, 2026-12-27

Nobody works on it now. The part that landed is described above; open is the rest, best taken after tonight's bake together with FIX.1939 and FIX.1895 (rivers come down, banks are not raised). Branch claude/fix-1845-1842-river-banks-fed486 is no longer needed.

## Note 2026-12-31

31 Dec, measured on main 96c9af9449: still so: 118814 lies 7.9 under its stream; 77 dry rooms lie under nearby water, 18 by more than 3. Detail: storage/topics/bugfixing-1230/w12-water.md.

## W13 measurement 2026-12-31

W13 31 Dec (measured on main's final levels, nothing built): planes step_rivers()/cut_course() on water rooms is overwritten by water_verdict.levels() (reach level wins), so the course let-down never reaches the final water; 51 course pairs still rise, 17 unheld and not in course_left (118795->118794). Letting water down along the course by rule: uphill 54->31 but 22 walked land-water exits newly over 4.6 and Sirannon down 14 units although the direction is right by the words (the source 14954 stands low). With diagonals and no cap: low rooms 77->19, 48 such exits. Needs a decision before a build. Detail: storage/topics/bugfixing-1230/w13/w13-findings.md.

## Note 2026-12-31

31 Dec: counted again on main (storage/topics/bugfixing-1230/o5-water/water-state.md); plan in two steps (PLAN.md there), reviewed. Step A (one direction, one level, let-down last) is being built on fix/water-one-level-0101. Step B (wider bank, land follows the river) waits for the user's answer.

## The user's rule for land, banks and rivers, 2026-12-31

The user, 31 Dec 2026, asked whether the walked land should come down together with a lowered river: "In theory, not? Do you mean the banks - then they might raise and there would be a valley for the river. The land in the valley either stays the same or goes down. The banks may do as they like, but not go below water level + epsilon". Reading of it, by the Bugfixing session: storage/topics/bugfixing-1230/o5-water/PLAN.md, last part.

## Independent review 2026-12-31 · dbb70b0db3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Gemini Neon
- day: 2026-12-31
- sha: dbb70b0db3
- verdict: land
- check: test_river_valley.py
- remaining: Walks over 4.6 and the low-rooms list are to be counted after the bake (review 370).
- source: <storage>/topics/bugfixing-1230/reviews/review-370.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
