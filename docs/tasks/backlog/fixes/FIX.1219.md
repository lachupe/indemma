---
id: "FIX.1219"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "R10 apart and narrow counts of water_verdict census go down after the next bake", "visual": "River Lhun 104398-104399 meet with no neck under 3 points in a picture"}
topic_plan: "self"
fast_check: "tests/test_water_verdict.py and tests/test_shores.py"
deep_check: "bake, water_verdict census and pictures of the capture rooms"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "verify-reviewer-1224", "model": "sonnet", "day": "2026-12-24", "sha": "4b335edf4ec6", "verdict": "land", "check": ["test_water_verdict.py"], "remaining": "bake, R10 census counts, picture of River Lhun 104398-104399 (cause there unproven; RIVER_THROUGH unchanged)", "source": "<storage>/verify-queue/review-green-1224.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1219 — R10 residue: water rooms of one river joined through a neck under 3 points, and shallow riverbank rooms whose water stands apart from the river beside them
## Goal and scope

Request: the user, 2026-11-01, on R10 (FIX.339): "narrow gaps always looked strange"; land R10 and see, and investigate.
FIX.339 brought R10 down by its causes (channel_guard, FIX.474) from 134 apart / 129 narrow to 16 / 37; this ticket owns
what the same check still counts (python3 -m bake.water.water_verdict census data/world, rule R10 channel_faults).
Outcome: rooms of water side by side keep their water joined, as wide as both are, for the two kinds the residue holds;
found and fixed at the stage that draws each room's water band, not pair by pair. Excludes marsh reaches (pools by the
user's 2026-11-02 rule) and the courses of river ends (FEAT.197).
Depends on: none (FIX.339 closed, FIX.474 done).
Constraints: tests guard rules, not map state; tests/water_verdict_ratchet.json's R10 rows only go down.

Fact and owner: no row yet (`tools/facts.py who water` names none for a room's water band); the fixing branch adds the row
with its drawn_check.

## Acceptance

- R10 apart and narrow go down by the cause; the ratchet lowered in the same branch.
- Two rooms of one river at one level meet with their river bands lined up across the shared side (no neck under
  CHANNEL_LEAST points) in a picture of one such pair (e.g. River Lhun 104398-104399 or Celebrant 21486-21487).
- A shallow riverbank room's own water joins the river beside it (Swanfleet 11890-11909 or Gladden Fields 101604-102063).

## Validation

python3 -m bake.water.water_verdict census data/world (R10 apart / narrow); tests/test_water_verdict_ratchet.py; a rule
test on a synthetic pair for the stage changed; pictures of one pair of each kind after the bake.

## Decisions and evidence

Residue sample, 2026-12-17, on main's shipped world (3c061f3ae0): 53 pairs (16 apart, 37 narrow); 41 of 53 are at the
same water level, so a step between levels does not explain them. Two kinds:
- River on river, narrow at one level: one river's two rooms joined through a 1-2 point neck, the bands not lined up
  across the shared side (FIX.339's first-look class): River Lhun 104360-104361, 104398-104399, 900-964-104397; Misty
  "On a River" 8077-8078-8079 (and 8076 at steps); Celebrant 21486-21487; Glanduin 12726-12727; Nen-i-Sul 5038-5039;
  Stockbrook 3042-3137; Bruinen 7066-7067; Silverlode 110750-110755.
- Shallow riverbank and wetland rooms (terrain SHALLOW, reaches not flagged marsh) whose own water is 5-18 of 64 points
  and stands apart from the river beside them: Swanfleet 11890-11917 (Hoarwell beside Grassy Riverbank, Grassy
  Wetlands, Soft Grounds; the Wet Path rooms), Gladden Fields 101579/101580/101591/101603/101604-102063 and 101629-101632,
  Midgewaters 4307-4351 and 4355-4359, Road to Grey Havens 1167-1174, Trollshaws 6786-18161.
Whether the second kind is meant to be pools (marsh-like, then the reach's marsh flag is the question) or bank water
that should reach the river is open; the words of those rooms decide it.
Full list: <storage>/ticket-analysis-1216/oldbugs-3b-results.md (FIX.339 residue sample).

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing; filed from FIX.339's closure (its residue).
Validation: census above
Next action: for two river-on-river pairs, compare the two rooms' wet columns at the shared side and find the stage that
draws each room's band; read the Swanfleet and Gladden rooms' words for the second kind.
Blockers / unverified: no picture yet of any residue pair.

## Capture rooms

Capture rooms: 104398 104399 11890 11909

## Fix 2026-12-24 (unrun)

Branch fix/1219-refix-1224 @ 4b335edf4e. Not gated, not sent for landing, not closed. Cause (read from the shipped data/world, not proven by a bake): closed_side_banks held water across a closed room side as a thread of radius 1 point along the room-middle lines, so the necks are straight threads 2 points wide. Second contributor: the planes tube half width wanders (wob 0.6-1.6) and dips under the R10 channel on parts of 12726, 7066 and 110750. closed_side_banks as the cause of 104398, 7066 and 110750 is by shape only: heights.json does not list them as closed. Change: CHANNEL_HALF = hypot(CHANNEL_LEAST, 1) / 2 points, in water_channels.py; the closed-side hold uses it (CLOSED_HOLD_LINE removed); the planes tube off the course never goes under it. Facts row water.channel added (open). Rule tests added in tests/test_water_verdict.py and tests/test_shores.py. Unrun: tests, gate, bake, census, pictures, facts check. tests/water_verdict_ratchet.json and its test no longer exist (removed in 1733ec51d0), so there is no ratchet to lower. Rebake: runs once: planes stage and what it wakes (python3 -m bake.needs --wakes planes gave no list in this unprepared worktree). Outputs expected to change: water and land along river channels and closed room sides, where threads widen to at least 3 points. Outputs that must stay equal: not verified. Not changed: RIVER_THROUGH = 2.0 in the planes clip past dry rooms (same 1-point radius, a possible remaining neck source). Open: the second kind (shallow riverbank and wetland rooms, Swanfleet 11890-11917, Gladden, Midgewaters, 1167-1174, 6786-18161) is untouched. Should their water be pools, or must the bank water reach the river? Look at after the next bake: 104398-104399, 8077-8079, 7066-7067.

## Note 2026-12-24

The user to the verification session, 2026-12-24, answering "a" to: "shallow bank rooms at Swanfleet (11890-11917): their water is cut off from the river. A (recommended): leave them as separate marsh pools. B: connect their water to the river." So the bank rooms stay as they are; fix/1219-refix-1224 (necks only) is the whole change.

## Independent review 2026-12-24 · 4b335edf4ec6 · verify-reviewer-1224

- reviewer: verify-reviewer-1224
- model: sonnet
- day: 2026-12-24
- sha: 4b335edf4ec6
- verdict: land
- check: test_water_verdict.py
- remaining: bake, R10 census counts, picture of River Lhun 104398-104399 (cause there unproven; RIVER_THROUGH unchanged)
- source: <storage>/verify-queue/review-green-1224.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
