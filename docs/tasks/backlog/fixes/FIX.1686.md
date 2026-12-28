---
id: "FIX.1686"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Bridge 116166 model underside clears room 12034 floor by 2.5 at the middle in the next bake's heights"}
topic_plan: "self"
fast_check: "python test_bridge_headroom.py"
deep_check: "bake verification bridge headroom check"
implementers: ["Bake", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "ed500c826702 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1686 — The river under the Mighty Tree Bridge 116166 rose toward its deck; the bake must keep a bridge's room clear of its underside
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A fixed bridge's model underside has at least 2.5 clear over the floor of the room below it at that room's middle, measured as tests/bridge_deck_crowd_smoke.gd measures it.
- The bake's verification fails when a fixed bridge has less, so the next bake reports it.
- The river's levels stay as the water rules make them; the deck, its ends and ways follow from the one record.

## Validation

Python tests: test_bridge_headroom.py. Smoke after the next bake: bridge_deck_crowd_smoke.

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

bridge_deck_crowd_smoke, red on the landed world of nb1224c (75eaca60e2), green need: 2.5 clear at the middle of the room below. World packs before and after the bake dbc409381a: 12034's floor -1.98 -> 0.80 (sides STSL -> FSFL), deck of 116166 stays at 3.51, gap 5.50 -> 2.71, so the trunk's underside hangs 0.95 to 1.88 over the floor. The river moved as a stretch: 11243-11250 up 1.3 to 3.5, 11252-11275 down 2.7 to 3.3. No other fixed bridge's gap changed by more than 0.3. First find which change of the package moved the stretch and whether those levels are intended (ledge and fall rules, bake/land/water_falls.py). Then either the river's level gives way under a fixed bridge or the bridge follows, plus a bake check on the gap. Needs a bake. Findings: bake-review-1221/checks/after-bake-map-reds-1225.md in storage.

## Note 2026-12-25

Decided by the Bake session 2026-12-25 from the room's text ("Built low and almost flat ... so close to the surface of the water"): bridge 11216 keeps its low deck, as an exception row with its reason. The river's new level stays: the texts back the dam and the deep pool above it.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
