---
id: "FIX.1774"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the whole-map count of buildings on a gate or wall is 0 or named"}
topic_plan: "self"
fast_check: "the named tests"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1774 — Tharbad: a hut stands on top of the north gate, and a dark zigzag trench runs beside it
## Goal and scope

Outcome: Tharbad: a hut stands on top of the north gate, and a dark zigzag trench runs beside it (picture a5-11540-town-above-high.png).
Constraints: the cause is cured where it arises, for every place it affects; no room list, no hand row over a rule.

## Acceptance

- No building stands on the north gate's top unless the words put one there.
- The trench is gone, or the room and words that want it are named.
- The whole map is asked for other buildings standing on a gate or wall.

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

2026-12-26, seen by a worker on FIX.1683's pictures; details and pictures at the end of storage/topics/bugfixing-1224b/1683-findings.md. I have not looked at it myself.

## Decisions and evidence

Two parts. Right furrow and thin line: earth 13.8 m high under walkable roofs, cured at 6c205219ea (needs step 7s). Left furrow: FIX.1918. The hut on the north gate is NO fault (Bugfixing, 26 Dec): it is part of the gate tower the user chose ('Yes, big tower', MAPEDIT.1522), modelled by hand in tools/house_lab/city_towers.py, as are the turrets on the corner towers. If the user wants it off, it is a map edit of one line and a rebuilt model.

## Independent review 2026-12-26 · 6c205219eaa4 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 6c205219eaa4
- verdict: land
- check: test_frame_land.py
- remaining: needs the bake (7s on); look at the foot of 11582; left furrow is FIX.1918
- source: storage/topics/bugfixing-1224b/review-independent-1774.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## House kit check 2026-12-30

Fix 6c205219ea is on main, reviewed as land. test_frame_land passes on tonight's world, and the furrow left over, FIX.1918, is done. No new picture.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
