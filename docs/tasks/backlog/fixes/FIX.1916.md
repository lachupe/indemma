---
id: "FIX.1916"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "wall pieces short of their edge counted per kit over the whole map are 0 or named, 113256 north among the cured"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate and a picture after the change"
landed: "a51690ca1f99 2026-12-28"
landed_work: "70cbfd784cc6"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
review: {"reviewer": "fresh Opus subagent", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["test_side_kits.py"], "remaining": "4641 and 101109 south, after FIX.1922", "source": "bugfix-1226/landed-five-review.md", "landed": "a51690ca1f99 2026-12-28", "topic": {}, "recorded_by": "9a7686a1-03f3-4834-8fb2-e72fd2753a33"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1916 — The mannish wall pieces leave a thin see-through slit at their stepped joints (4641, 101109 south)
## Goal and scope

Outcome: wall pieces of a kit fill the side they stand on, up to its edge.
Found in the reviews of FIX.1893 and FIX.1909, not reported by the user.
Constraints: cured at the cause for every place it affects; no room list; no model changed without House Kit's word.

## Acceptance

- 113256 north: no strip of sky or black shows between the door and the orcish wall panel.
- Every wall kit is counted over the whole map: pieces that stop short of the edge they should fill are 0, or named with the reason.
- 4641 and 101109 south (mannish slits) are looked at again once FIX.1922's turned models are in main; until then they are named as waiting for it.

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

## Decisions and evidence

From the review of FIX.1893 (review-independent-1893.md, point 3): kit piece mannish/wall, slit at the stepped joints, seen beside ordinary bays too, so it marks no way. Belongs to the house kit.

## Likely the same cause

26 Dec (Bugfixing): FIX.1922 proved that the mannish panels have stones wound inside out; look at this one again once the turned models are in, before any other work.

## Orcish panels have it too, 2026-12-26

Found by the FIX.1909 session: at 113256 north a strip of sky shows beside the door because the stone of the orcish wall panels stops up to 0.19 short of the edge they are meant to fill. Same kind of fault as the mannish pieces of this ticket: count every wall kit, cure where the pieces are made or fitted, not per room. Not measured for other kits yet.

## Scope 2026-12-27

Taken by Bugfixing laptop: the wall pieces that stop short of the edge they should fill (orcish at 113256 north, up to 0.19), counted for every kit. The mannish slits are looked at again only with FIX.1922's turned models in (Bugfixing's branch fix/1922-wall-gaps-1226, not in main yet).

## Independent review 2026-12-27 · 2986aaab7310 · indemma-reviewer-a07b4d51

- reviewer: indemma-reviewer-a07b4d51
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 2986aaab7310
- verdict: land
- check: test_side_kits.py
- remaining: 4641 and 101109 south wait for FIX.1922; picture of 113256 north after the bake
- source: <storage>/bugfix-1226/review-1916-2034.md
- recorded_by: de52c945-873b-42b2-9429-6602102e5a67

## Checked by the lead

2026-12-27, Bugfixing laptop: diff read whole, gate PASSED on 2986aaab73, review LAND, merged into fix/bugfixing-laptop-1227d. Not baked, not seen in a picture. After the bake: 113256 N, 116613 N, 101335 S, 105227 W, 111188 E. Leftovers: FIX.2040, FIX.2041.

## Look again after the next bake: 8512 west

Main e741f3eda2 shows a thin bright upright slit in the rock wall just above the cave mouth at 8512 west (storage/bugfix-1226/after-nb3-pics2/w8512.png). Not established whether the wall fixes in fix/bugfixing-laptop-1227k close it; look after the bake that takes them.

## Checked after bake nb4 (2026-12-28)

Picture n113256 beside the one before (1909-pics6): the strip of sky beside the door is gone. 4641 and 101109 south wait for FIX.1922.

## Independent review 2026-12-28 · 6bd69ee95379 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: test_side_kits.py
- remaining: 4641 and 101109 south, after FIX.1922
- source: bugfix-1226/landed-five-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
