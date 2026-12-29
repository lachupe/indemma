---
id: "FIX.1694"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "the west side of 111064 shows its cliff after the bake"}
topic_plan: "self"
fast_check: "tests/test_planes_tiles.py"
deep_check: "next bake and a picture"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "12e9eaec03d9 2026-12-26"
landed_work: "12e9eaec03d9"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1694 — Two stated cliffs beside tree platforms are left out: 107548 north and 111064 west
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 107548 north and 111064 west show the rise their texts state, on the room's own side of the edge.
- No point of the tree platforms' cells moves.

## Validation

Capture rooms: 111064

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

## Note 2026-12-25

With FIX.1692 no wall is laid in a tree platform's cell, on either side. 107548 Dark Woods north (up 4.6, 'the rugged terrain rises too steeply') and 111064 Corner in the Dark Woods west (up 10, 'a high cliff rises from the ground to the west and north'; north is kept) lose the rise their texts state; the sides stay closed and record it. Wanted: the rise on the room's own side of the edge, the platform's cell left free. Source: storage/bake-review-1221/checks/review-1692-v2-1225.md.

## Note 2026-12-25 16:40: reviewed, handed over

fix/1694-1225 @ 12e9eaec03, needs the bake (step 5). Third review LAND; bank heights in the proofs are the author's, no real tile solve or bake ran.
- Both sides stand on the final land: 107548 north 3.20, 111064 west 3.18, 2.80 asked. No point of the 26 platform cells moves.
- Open, to look at after the bake: 111064's west cliff stands straight on the cell line (8 points, step 3.85). straight_faces.wander_off would bend it, but tore
  it down to the platform's low land, so it is held there. The user's rule is "nothing natural on a cell line"; a bend inside the room's own cell would keep both.

## Look 2026-12-26 on main d8e79d7a0e

107548 north good (broad rise on the far edge). 111064 west not good: one sharp pyramid of ground mid-side, not a cliff, land falls to both sides of the point (picture <storage>/rented/results/main-1226-024312-726413/pics/e111064_270.png). Guess, not measured: one raised grid point with neighbours held by the tree platform cells. Seen by Bug fixes and Bake maintenance. Stays open for 111064.

## Decisions and evidence

2026-12-26, from FIX.1773: not a water bank; 111064 west is a needle at height point (7337,2083) inside the room's own kept box.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
