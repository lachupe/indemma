---
id: "FIX.1783"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit track"
verification: {"visual": "Road, hedge gap and white bridge on one line from 21821 north; the city unmoved"}
topic_plan: "self"
fast_check: "test_side_small"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["House kit worker", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
landed: "38412f19e5a4 2026-12-30"
landed_work: "86302ed4ebcf"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1783 — Lorien 21821 north: the city's white bridge is drawn 8 m east of the road and the gap in the hedge
## Goal and scope

Request: found under FIX.1748; the user, 2026-12-30: "Yes, bend the road, leave the city in place".
Outcome: the road north of 21821 and the gap in the hedge lead onto the city's white bridge. Caras Galadhon's model is not moved.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From 21821 looking north the road, the hedge gap and the bridge's near end lie on one line; the road bends to them without a step or a jump.

Capture rooms: 21821

- The city's model and its place are unchanged; no gap leads to open water; the figure walks 21821 north on the road and over the bridge.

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

2026-12-26, found under FIX.1748: MAPEDIT.1526 centres the city on the fosse (x 440.5), the road room stands at x 440. Either the city model moves or the gap and the road follow the hand's front (bake). A hand's placement: ask the user before moving it. Pictures: storage/rented/results/fix-1748-house-front-walk-1225-1226-041552-1860983/pics. Seen by the worker, not by me.

## Decisions and evidence

2026-12-26, review of FIX.1748: the hedge gap of 21821 leads to open water, the gate lane lies 8 m east. MAPEDIT.1526 records that the white bridge itself is not drawn.

## Note 2026-12-30

The user, 2026-12-30: "Yes, bend the road, leave the city in place". The road and the hedge gap move to the bridge; Caras Galadhon is not moved.

## Note 2026-12-30

Measured 2026-12-30 (storage/topics/galadhon-road-1230): road and hedge gap at 0, walk to +5.25 (through the thicket), bridge at +8, on the cell line where a road cannot go. Way chosen by the House kit lead under the user's "bend the road, leave the city in place": road, gap and walk go to about +5.25, and only the near end of the white bridge swings over to meet them; gate, wall and city keep their place.

## Note 2026-12-30

On house-kit/next-bake2-1230 @ 52a7848dc8 for the 14:30 bake if its gate is green; review's blocker (folders.json) fixed

## House kit check 2026-12-30

Fix 38412f19e5 is on main: at Caras Galadhon the road, the gap in the hedge and the bridge are laid on one line. No new picture was taken.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
