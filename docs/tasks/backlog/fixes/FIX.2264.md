---
id: "FIX.2264"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Fornost reshaping"
verification: {"visual": "Follow Craftsmen\u2019s Alley past the tailor to Jester\u2019s Corner"}
topic_plan: "self"
fast_check: "test_open_air.py"
deep_check: "test_street_fronts.py and measure actual lane join and tailor clearance"
review: {"reviewer": "craftlook", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "7206eb56e773", "verdict": "land", "check": ["test_open_air.py", "test_street_fronts.py"], "measured": "3.6 m shared join, 2.4 m tailor door, 5.51 m east plot", "remaining": "Check drawn shops and turn at Jester\u2019s Corner in the release build", "source": "storage/fornost-city29/crafts-review.md and scratch test_crafts_join.py (parent failed, tip passed)", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "handed-over"
branch: "fix/fornost-crafts-29@7206eb56e7735fbf777e46fec24759362b252644"
worktree: "mume3d-fornost-crafts"
stage_note: "Godot space_dump identical, 3/10 room fingerprints changed (3921, 3922, 3874), east foundation present, west open, 32 tests and differential check passed. Evidence storage/fornost-city29/crafts-*. Release look pending."
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-crafts", "branch": "fix/fornost-crafts-29@7206eb56e7735fbf777e46fec24759362b252644", "started": "2026-12-29T08:37:24Z"}
---

# FIX.2264 — Fornost — keep Craftsmen’s Alley narrow through the tailor’s shop
## Goal and scope

The user asked “Contine fixes” and “And go deep on the coty issues. There is a great twisted street, for example. Look for solutions, fix issues and bugs” within the city instance only. Preserve all ways and plots, outside icons and gates under ADR 0496.

## Acceptance

- From the market, 3921 and 3922 meet on axis at the same width. Carry the shop frontage along the blank east flank only. Preserve west to the tailor and open smoothly into Jester’s Corner.
- Only change the internal profile for 3922. The existing street.side_ground owner is StreetDressing, with lane fronts read by open_air.lane_fronts.

## Validation

Capture rooms: 3921, 3922, 3874, 3860, 3887

Measure the shared edges and front against the actual frame and exits. Check test_open_air.py and test_street_fronts.py. Inspect the continuous approach when the build is available.

## Decisions and evidence

Both rooms are named Craftsmen’s Alley. The first is tightly packed and the second crowded by merchants. Only the first has an alley profile. The armoury enters from the south and has no west exit. Lead choice on 29 December 2026 is to use the first lane’s measurements at the join and flare at the corner.

## Handoff / resume

Pending profile and checks.

## Independent review 2026-12-29 · 7206eb56e773 · craftlook

- reviewer: craftlook
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 7206eb56e773
- verdict: land
- check: test_crafts_join.py, test_open_air.py, test_street_fronts.py
- remaining: Check drawn shops and turn at Jester’s Corner in the release build
- source: storage/fornost-city29/crafts-review.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Independent review 2026-12-29 · 7206eb56e773 · craftlook

- reviewer: craftlook
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 7206eb56e773
- verdict: land
- check: test_open_air.py, test_street_fronts.py
- measured: 3.6 m shared join, 2.4 m tailor door, 5.51 m east plot
- remaining: Check drawn shops and turn at Jester’s Corner in the release build
- source: storage/fornost-city29/crafts-review.md and scratch test_crafts_join.py (parent failed, tip passed)
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851
