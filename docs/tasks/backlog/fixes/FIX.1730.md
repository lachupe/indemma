---
id: "FIX.1730"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"visual": "93651 from the west: no hobbit front stands free beside the sentry house"}
topic_plan: "self"
fast_check: "the whole-map check of entrance fronts"
deep_check: "landing gate and the picture or count named in the verification"
landed: "bf6cdabed49b 2026-12-25"
landed_work: "9848fd8bfc68"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "bf6cdabed49b", "verdict": "land", "check": ["house_parts_smoke"], "remaining": "pictures of 93651 right after the start and settled", "source": "storage/topics/bugfixing-1224b/review-independent-1730.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "bf6cdabed49b 2026-12-25"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1730 — A hobbit front with a round green door stands alone on the ground beside the stone sentry house at Tharbad's north gate (93651, by 11214 east)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 93651 from the west: no hobbit front stands free beside the sentry house.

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

## Origin, 2026-12-25

Moved out of FIX.1683 (small faults of the closing pictures). Picture storage/rented/results/fix-sentry-floor-1685-1225-1225-021809-2451552/pics/s-93651-user.png: a flat face with a round green door in a pale ring and two round windows stands free west of the sentry house's own west wall, on the side of 11214 east. No hobbit house is there. Acceptance: the front is gone or is the sentry house's own fitting door; the way in stays visible and clickable; every other place with a front of another people's house is counted and listed.

## The user, 2026-12-25

"Oh, yeah. The door just appeared out of nowhere. Please, make sure to dig to the root causes of such error." So the ticket also asks: which change brought the door, the chain from the drawn door back to the step that should have refused it, and a check over the whole map that is red on this place before the cure.

## Capture

Capture rooms: 93651

## Independent review 2026-12-25 · bf6cdabed49b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: bf6cdabed49b
- verdict: land
- check: house_parts_smoke
- remaining: pictures of 93651 right after the start and settled
- source: storage/topics/bugfixing-1224b/review-independent-1730.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Pictures 2026-12-25

93651 from three sides on fix/1730-stray-front-1225: no hobbit front stands beside the sentry house (storage/rented/results/fix-1730-stray-front-1225-1225-135004-1893899/pics). A first picture right after the start is still wanted; it is in the laptop's run on ready-1225i.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
