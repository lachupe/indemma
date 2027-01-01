---
id: "FIX.1842"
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
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing laptop", "FIX.1845/1842 session", "a7ee910a-777f-44de-a4ca-93f747924e99"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Gemini Neon", "day": "2026-12-31", "sha": "dbb70b0db3", "verdict": "land", "check": ["test_river_valley.py"], "remaining": "The review counts low dry rooms by water cut from 77 to 17, so 17 remain; low-bank and walk counts after the bake are not yet taken.", "source": "<storage>/topics/bugfixing-1230/reviews/review-370.md", "landed": "5ed23b78cad7 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.1842 — A dry room near the water but diagonal or offset to it gets a floor under the water level
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The rule for what counts as a low bank is written down (FIX.1845) and this group is taken from its count.
- No dry room beside a water reach stands under its level unless its words say so, or the reason is named; whole-map count before and after.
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

Found 2026-12-26 by the laptop session on FIX.1789, from the kept bake (no fault of a hand height). Water room, side, level, ground behind: 71268 east 9.30, 8.21 (forest road 8777 at 8.20); 708 east 25.39, 24.47 (forest 693 at 21.75); 110809 east 24.25, 22.93 (forest 110801 at 20.12; the words say a steep gorge, so read them first). Cause as found, to be checked: bake/land/bank_levels.py bank_floors() looks only at rooms that share a side with the water, so these rooms never count as its bank. Done when: no dry room beside a water reach stands under its level unless the words say so, with the whole-map count before and after. Table: laptop storage/bugfix-1226/1789-findings.md.

## Correction 2026-12-26

The whole-map count behind this ticket is not settled (centre-line scan 18 sides, strip scan 38). FIX.1845 writes the rule and the new count first; take the list of this group from there.

## Readings 2026-12-26

The three examples read on the kept bake and the room words. 71268 and 8777 stand two cells apart with an empty cell between: an empty-cell bank, not this group. 708 and 693 stand two cells apart and room 706 holds between them: no fault at 693; the real case there is the diagonal room 707, 1.5 under 708. 110809's words say a steep-sided gorge and 110790 behind it stands at the water's level: no fault. The group is taken from tools/low_banks.py.

## Independent review 2026-12-26 · 30a827fde658 · fresh Opus reviewer subagent

- reviewer: fresh Opus reviewer subagent
- model: opus
- day: 2026-12-26
- sha: 30a827fde658
- verdict: land
- check: test_bank_kept.py
- remaining: Lands as a part, the ticket stays open. 78 rooms of the kept bake still under water by more than 0.3; the 5h passes and the stream at 118771/118814 (FIX.1845, after 1225k); empty-cell banks (FIX.1890); 11 rooms given up to uphill water (FIX.1895); 30 yield rows in 27 rooms; two new water-fin points at the ford 14004/13998. The re-solve differs from the bake's own in 235 rooms by over 0.05, not proven why: count again after the next bake. No test for the hand-overs at fine_stage.py, world_bake.py (silent) and planes_faces_stage.py (bounds).
- source: reviewer's report to the building session, 2026-12-26; <storage>/bugfix-1226/1842-findings.md
- recorded_by: a7ee910a-777f-44de-a4ca-93f747924e99

## Part ready to land, 2026-12-26

Branch claude/fix-1845-1842-river-banks-fed486 @ 30a827fde658693eb3f8d7c9015cf0d688aca2cf, no Fixes line, the ticket stays open. The bank round of the plane solve: 25 rooms of the kept bake come out from under water, none go under, no new steep exit, no newly broken order or bound; blades 1451 to 1453 and water fins 88 to 90 on three sample areas. Gate --landing passed on that SHA; needs a bake (plane solve and after). Count the rooms again after it.

## Note 2026-12-26

Part merged on fix/bugfixing-laptop-1226c @ 7c8cd5370cddbe05ba056566eea33d98076ac56e (with FIX.1892 and FIX.1796), landing gate passed on that SHA; handed to Bake maintenance. Ticket stays open. After the bake: tools/low_banks.py again (wanted 78 left of 103), and look at 118799, 15008.

## Released, 2026-12-27

Nobody works on it now. The part that landed is described above; open is the rest, best taken after tonight's bake together with FIX.1939 and FIX.1895 (rivers come down, banks are not raised). Branch claude/fix-1845-1842-river-banks-fed486 is no longer needed.

## Note 2026-12-31

31 Dec, measured on main 96c9af9449: still so; diagonal and offset neighbours alone would cure at most 24 of 77 dry rooms under nearby water. Detail: storage/topics/bugfixing-1230/w12-water.md.

## W13 measurement 2026-12-31

W13 31 Dec (measured on main's final levels, nothing built): planes step_rivers()/cut_course() on water rooms is overwritten by water_verdict.levels() (reach level wins), so the course let-down never reaches the final water; 51 course pairs still rise, 17 unheld and not in course_left (118795->118794). Letting water down along the course by rule: uphill 54->31 but 22 walked land-water exits newly over 4.6 and Sirannon down 14 units although the direction is right by the words (the source 14954 stands low). With diagonals and no cap: low rooms 77->19, 48 such exits. Needs a decision before a build. Detail: storage/topics/bugfixing-1230/w13/w13-findings.md.

## The user's rule for land, banks and rivers, 2026-12-31

The user, 31 Dec 2026, asked whether the walked land should come down together with a lowered river: "In theory, not? Do you mean the banks - then they might raise and there would be a valley for the river. The land in the valley either stays the same or goes down. The banks may do as they like, but not go below water level + epsilon". Reading of it, by the Bugfixing session: storage/topics/bugfixing-1230/o5-water/PLAN.md, last part.

## Independent review 2026-12-31 · dbb70b0db3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Gemini Neon
- day: 2026-12-31
- sha: dbb70b0db3
- verdict: land
- check: test_river_valley.py
- remaining: The review counts low dry rooms by water cut from 77 to 17, so 17 remain; low-bank and walk counts after the bake are not yet taken.
- source: <storage>/topics/bugfixing-1230/reviews/review-370.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
