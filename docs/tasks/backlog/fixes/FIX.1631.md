---
id: "FIX.1631"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "indoor_bridge_ground_smoke: an indoor bridge room lays no ground below its deck unless stated"}
topic_plan: "self"
fast_check: "indoor_bridge_ground_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
landed: "2a756297ce05 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "independent reviewer", "day": "2026-12-24", "sha": "2a756297ce05", "verdict": "land", "check": ["indoor_bridge_ground_smoke"], "source": "storage/topics/bugfixing-1223/review-1631.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "2a756297ce05 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1631 — Indoor bridge rooms lay paving below the bridge where the words name none (5110 Bridge across the Fissure)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In an indoor instance no ground is drawn below a bridge room's deck (5110), unless words or a hand line state one there.

## Validation

- `indoor_bridge_ground_smoke`: an indoor bridge room lays no ground below its deck, one with `below` in data/props/bridges.json keeps it.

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

The user, 2026-12-24, on compare/r5110-se.png (FIX.1325), verbatim: "Also there is this cobblestone ground terrain below the bridge, which is unnecessary in indoor instances, unless specified other way around (by descs for example)". Outcome: in an indoor instance no ground is drawn below a bridge room's deck, unless the room's or its neighbours' words, or a hand line, state one there. Evidence: 5110 (INDOORS, Weathertop) is 'a slightly arched bridge' over 'the great underground scar'; room_floors.json gives it flagstones, the stuff of the bridge itself. Candidates counted by <storage>/topics/bugfixing-1223/indoor-bridges.py: 53 indoor and city rows of data/props/bridges.json, of them in Moria with a chasm in the words 37440-37442, 37520, 37521, 37770, 37771; the ones the words do not settle: 96669, 96671, 96685. Kept: water under a bridge, a room that lies below, what the words name. Related: FEAT.146 item I5 (decks over a void in instances). Capture rooms: 5110, 37771, 37441.

## Note 2026-12-24

Built 2026-12-24: fix/1631-no-ground-below-indoor-bridges-1224 @ 7f37ea39569f2f7d2e08d1f16c8cd68add32e081. 8 of 8 smokes on the rented machine. 30 indoor rooms lose the floor, 7 keep it by `below` in data/props/bridges.json. Pictures before and after: <storage>/topics/bugfixing-1223/compare/1631/. Needs a bake (room tiles). Review running.

## Independent review 2026-12-24 · 2a756297ce05 · independent reviewer

- reviewer: independent reviewer
- day: 2026-12-24
- sha: 2a756297ce05
- verdict: land
- check: indoor_bridge_ground_smoke
- source: storage/topics/bugfixing-1223/review-1631.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Ready for the bake after 2026-12-24's: fix/1631-no-ground-below-indoor-bridges-1224 @ 2a756297ce0569b91598902528a92bbb3c484de4, 4 of 4 smokes. 29 rooms underground lose the floor; 7 keep it by `below`. 110131 Plank stays a dark drop: its words name water and darkness below, the floor drawn there was neither. Not checked: dry_span() (instance_surround.gd, frame_land.gd) for a changed room standing in a land frame.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
