---
id: "FIX.1736"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"visual": "113746 and 38004 opened: the house's own floor is whole on both sides of the figure"}
topic_plan: "self"
fast_check: "house_floor_map_smoke"
deep_check: "landing gate and the picture or count named in the verification"
landed: "16890b9a9932 2026-12-25"
landed_work: "9848fd8bfc68"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "e9192d0f409c", "verdict": "land", "check": ["cover_house_floor_smoke"], "remaining": "pictures of 113746 and 38004: the figure's head stays under the lintel", "source": "storage/topics/bugfixing-1224b/review-independent-1736.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "16890b9a9932 2026-12-25"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1736 — In an opened house the model's own floor ends in a straight line at the figure's feet and grass shows in front of it (113746 Ruined Farmhouse)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 113746 and 38004 opened: the house's own floor is whole on both sides of the figure.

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

Seen in the pictures of FIX.1678 (storage/rented/results/fix-1678b-1225-1225-pics-b1a71bf2/pics/n0.png, n180.png); the reviewer's reading, not proven by a run: the opening of a house spares only what lies under 0.25 above the figure's feet (SightCone.house_amount, KNEE), and this model's floor top lies 0.49 to 0.50 above the model's foot. The figure seems to stand at foot height, half a unit inside the floor. So the cone cuts the floor on the camera's side, up to the plane through the figure. Lead for the root: the standing height in a house drawn by a model should be the model's floor. Count all model houses that open (9 in the world). Source: storage/topics/bugfixing-1224b/review-independent-1678c.md.

## Capture

Capture rooms: 113746, 38004

## Independent review 2026-12-25 · a8e4785fa129 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: a8e4785fa129
- verdict: land
- check: house_floor_map_smoke
- remaining: pictures of 113746 and 38004: the figure's head stays under the lintel
- source: storage/topics/bugfixing-1224b/review-independent-1736.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Bugfixing 2026-12-25

Pictures: the floor of 113746 is whole on both sides of the figure. Left: grass blades stand through it, because the grass rule (cover_clutter.roofed_floor) covers only rooms with sky roofed and 113746 is open. Goes on as fix/1736b-grass-on-model-floor-1225 on top of ready-1225i.

## Independent review 2026-12-25 · e9192d0f409c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: e9192d0f409c
- verdict: land
- check: cover_house_floor_smoke
- remaining: pictures of 113746 and 38004: the figure's head stays under the lintel
- source: storage/topics/bugfixing-1224b/review-independent-1736.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
