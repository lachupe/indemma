---
id: "FIX.2003"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "774 north shows no black wedge"}
topic_plan: "self"
fast_check: "a red test at the cause"
deep_check: "landing gate"
landed: "d4b49337e0e3 2026-12-28"
landed_work: "aa6f7ab4b59f"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "57462a6cf268", "verdict": "land", "check": ["instance_surround_smoke"], "remaining": "a look by day at a great cavern with a mouth, and at a roofed room that sees outside", "source": "storage/topics/bugfixing-1224b/review-independent-105.md", "landed": "d4b49337e0e3 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2003 — Room 774 north: a black wedge stands between the sky and the valley seen through the doorway
## Goal and scope

Request: a black wedge between the sky and the valley, seen from 774 through the north doorway.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- What draws the wedge is named by a run with layers hidden.
- 774 north shows sky and land that meet; the strip at 545 north is explained.
- Every other room with the same cause is counted.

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

## Found 2026-12-27 (FIX.1909 pictures)

From room 774 (mine gate room), looking north through the doorway: a near-black V-shaped wedge lies between the sky and the green valley. It is on plain origin/main 7f21d64c93 too and unchanged on FIX.1909 @ 230bb07302 (pixel 25,31,38 before and after the sky's below-horizon colour was changed there, so it is not that dome colour; what draws it was not traced). Pictures: <storage>/bugfix-1226/1909-final/b774n_day.png and today/b774n_today.png. Also seen at 545 north on the FIX.1909 branch: a narrow strip of sky colour between the doorstep and the near edge of the flat plain, where no ground is drawn (it was dark before). No fix made.

## Independent review 2026-12-28 · aa7b07fcffd1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: aa7b07fcffd1
- verdict: land
- check: instance_surround_smoke
- remaining: By day, one great cavern with a mouth: the apron may show a seam beside the now lit hill. 774 at night, and one roofed room that sees outside.
- source: storage/topics/bugfixing-1224b/review-independent-92.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec: before and after pictures accepted (774 north: the black hill is lit rock). Own commits cherry-picked to fix/bugfixing-nobake-1228c @ 01b4ab4b00. Review 92: LAND. The joint branch is not gated yet; it waits for FIX.1956 and FIX.2012 so that one gate serves all.

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: 774 north at night holds: the opening is dark, no bright hill (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/2003_774n_night.png). A great cavern with a mouth by day is still to be looked at.

## Independent review 2026-12-28 · 57462a6cf268 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 57462a6cf268
- verdict: land
- check: instance_surround_smoke
- remaining: a look by day at a great cavern with a mouth, and at a roofed room that sees outside
- source: storage/topics/bugfixing-1224b/review-independent-105.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
