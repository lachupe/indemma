---
id: "FIX.2034"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "holes in the rock over a door counted over the whole map are 0 or named, 116613 north among the cured"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate and a picture after the change"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
landed: "0a0751653abd 2026-12-28"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2034 — 116613 north: a hole in the cave rock above the door shows the ceiling of the built room beyond
## Goal and scope

Outcome: 116613 north: every doorway stands where the baked walk crosses its line, and the wall is closed over and under it.
Ruled by the lead (Bugfixing laptop) 2026-12-27 on the trace of the session wall-gaps; its first trace (a climb in the cave at 116613) was withdrawn after a check against layout.var.
Constraints: cured at the cause for every place it affects; no room list.

## Acceptance

- 116613 north: door and way stay, the wall over the door is closed (the baked walk crosses there at the cave's floor).
- Every doorway's foot is compared with the walk's height at its line over the whole map (39 of 3442 stand too low on 2026-12-27); 0 left, or each named with its reason.
- 60218 south and 37391 south stay open (FIX.1892).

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

## Seen

2026-12-27 by Bugfixing laptop on main afe17b05de (after the bake nb2), not reported by the user. Picture <storage>/bugfix-1226/landed-nb2/n116613.png: 116613 looking north, the way is open (FIX.1892), but above the door frame a hole as wide as the door, up to the picture's edge, shows the dark masonry ceiling of the built room beyond. At f11535441e (before FIX.1892) the same view was closed rock over a shut door (Bugfixing, 1791-findings.md), so first ask whether FIX.1892's height rule opened too much. Split from FIX.1791. Wanted: closed over the door; the class counted over the whole map; cured at the cause, no room list.

## Independent review 2026-12-27 · 2986aaab7310 · indemma-reviewer-a07b4d51

- reviewer: indemma-reviewer-a07b4d51
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 2986aaab7310
- verdict: land
- check: test_side_frames.py
- remaining: picture of 116613 north after the bake; look at 101335 south, 105227 west, 111188 east
- source: <storage>/bugfix-1226/review-1916-2034.md
- recorded_by: de52c945-873b-42b2-9429-6602102e5a67

## Checked by the lead

2026-12-27, Bugfixing laptop: diff read whole, gate PASSED on 2986aaab73, review LAND, merged into fix/bugfixing-laptop-1227d. Not baked, not seen in a picture. After the bake: 113256 N, 116613 N, 101335 S, 105227 W, 111188 E. Leftovers: FIX.2040, FIX.2041.

## After the nb4 bake: 116613 good, 101335 south wrong (2026-12-28)

Pictures storage/bugfix-1226/after-nb4-pics. 116613 north: the hole over the door is closed. 105227 west, 111188 east: door at the floor. 101335 south (Vineyards, portal to 104099): FAULT of this fix: the opening stands in the upper course, boards close it at the ground. with_crossing() lifts a one-faced doorway to walk_line.crossing(), which reads the room's flat record floor 9.645, while the road lies on land that slopes down there.

## Second cause: 105227's floor (2026-12-28)

The review (bugfix-1226/2034-hillside-review.md) found the garden path 105227 is a stated ramp but drawn level: RoomFloor.own_ground() dropped the ground record of a realised room. Cured on the branch; needs room tiles (8t) baked with step 7s. Left: the two indoor hillside rooms 104156, 111190 are drawn level while their doors take the slope, under 0.02 apart today.

## Independent review 2026-12-28 · 0a0751653abd · indemma-reviewer-ab11bbab

- reviewer: indemma-reviewer-ab11bbab
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 0a0751653abd
- verdict: land
- check: test_side_frames.py
- remaining: after the bake: pictures of 101335 south and 105227
- source: bugfix-1226/2034-hillside-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Note 2026-12-28

After package nb5-1228 lands: pictures of 101335 south and 105227, then close and delete branch fix/doorway-hillside-1228. Bugfixing laptop ends 2026-12-28; notes: storage/bugfix-1226 on arch (HANDOVER-2026-12-28.md).

## Verification 2026-12-28: failed

The landing a3dc2e22eecb names it in a `Fixes:` trailer, but its rooms (116613) printed the same before and after the package (tools/room_changes.py show FIX.2034): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

28 Dec, closing picture on storage/topics/bugfixing-1224b/seen-nb5-closing.png (main 1b3a1ecfb6), judged by the bug fixing session: 116613 north, door and way stand, the wall over the door is closed by rock (darker than the rock beside it). Still owed: the count of doorway feet over the whole map (0 left or each named) and an independent review.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
