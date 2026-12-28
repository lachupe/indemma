---
id: "FIX.2152"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Unfound shows no way; found and shut the boulder fills the mouth; open the mouth is free"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "15bfc7f7d173 2026-12-28"
landed_work: "24765a6e9ab4"
review: {"reviewer": "two independent Opus reviewers (fresh, read only); the last one-line correction checked by the lead", "model": "opus", "day": "2026-12-28", "sha": "15bfc7f7d173", "verdict": "land", "check": ["knob_way_smoke", "door_leaf_fit_smoke"], "remaining": "a look at the final seating at 105261 north (stone door) and 13448 north; the unfound state is proven by the test only", "source": "storage/bugfixing-ten-1227/review-2152b.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "15bfc7f7d173 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2152 — The hidden boulder door 108657 south shows an empty cave mouth
## Goal and scope

Seen 2026-12-28 on main 6bd69ee953 (nb4 bake) while picturing MAPEDIT.1132. The way 108657 south / 111069 north is a hidden
door: ways.json.gz says kind portal, leaf boulder 2.0 x 3.65, cover rocks, frame kit_gate gate_rock, face a in the world.
From room 108657 looking south the rock arch stands with an empty mouth: neither the boulder nor the hedge cover fills it.
The view from above (orbit) shows a rock mound labelled "rock" there and dark stones on its south side. The cause is not established; the
capture may have treated the door as found.

Pictures: <storage>/rented/results/main-1228-081429-3647270/pics/moss1.png and moss1room.png (main); the same on branch
mapedit/1132-1227, so not caused by it.

## Acceptance

- 108657 looking south, door not found: nothing shows that a way is there.
- Found and closed: the boulder fills the mouth. Opened: the mouth is free from both rooms.

Capture rooms: 108657, 111069

## Validation

Checks: door_leaf_fit_smoke.

## Independent review 2026-12-28 · 15bfc7f7d173 · two independent Opus reviewers (fresh, read only); the last one-line correction checked by the lead

- reviewer: two independent Opus reviewers (fresh, read only); the last one-line correction checked by the lead
- model: opus
- day: 2026-12-28
- sha: 15bfc7f7d173
- verdict: land
- check: knob_way_smoke, door_leaf_fit_smoke
- remaining: a look at the final seating at 105261 north (stone door) and 13448 north; the unfound state is proven by the test only
- source: storage/bugfixing-ten-1227/review-2152b.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
