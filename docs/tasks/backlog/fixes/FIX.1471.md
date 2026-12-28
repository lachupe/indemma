---
id: "FIX.1471"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At 103155 no blue strip shows along a wall foot and no blue wedge beside the room, from the overview camera"}
topic_plan: "self"
fast_check: "covering tests of the changed files"
deep_check: "look at 103155 in the game after the next bake or import"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Tickets Verification", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "d6c7de5233de 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1471 — 103155: blue strips at the wall feet and a blue wedge
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 103155 (the-last-bridge-fortress) no blue strip shows along a wall foot and no blue wedge stands beside the room, from the overview camera.
- Source of the finding: storage/orga-audit-1221/verify-reopened-1222.md (picture storage/ticket-shots/reopened-1222/fix1243-whole.png). The stepped hole there is FIX.1476, not this ticket.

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

Cause: in a frame with a land only the surround's rock mesh is shown; surround faces straddling a land ROCK column (held only by underground rooms) were classed ground by their corners and drawn by neither. Change: SurroundField.over_land_gap(), used by SurroundMesh.make(); two checks in tests/frame_land_made_up_smoke.gd. Branch fix/1471-wall-foot-strips-1224 @ d6c7de5233, pushed, not handed over, no PLEASE LAND. Unrun: no Godot, tests, import, gate or screenshot (test machine closed); cause inferred from code and the baked land kinds, not seen fixed. Look at 103155: wall feet of the north gap and the south-west foot; also that no soil slivers stand over low green land along those columns.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
