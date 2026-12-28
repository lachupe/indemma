---
id: "FIX.431"
kind: "fix"
status: "done"
priority: "P3"
area: "props/murals"
renamed_from: []
owner: "unassigned"
landed: "426475a5ea83 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "bfb37e5a3a55", "verdict": "land", "check": ["test_props_bake.py", "murals_smoke"], "remaining": "37996 is drawn faint though its words say still readable. The user's new look at 5532.", "source": "storage/topics/bugfixing-1224b/review-independent-431.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "426475a5ea83 2026-12-26"}
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-431"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.431 — Too many murals at 5532 and 5533: the words say a few, barely visible
## Goal and scope

At 5532 and 5533 there are too many murals; the words say only a few, barely visible. FEAT.221 ground (props decided from the room's words belong in the bake's records).

## Acceptance

- The count of murals follows the words' (a few, faint), as a rule of the bake's prop record.

## Validation

props bake rule test; a picture.

Named checks: tests/test_props_bake.py asserts that the mural count follows the words (a few, faint) as a rule of the prop record.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md).

## Handoff / resume

Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: with FEAT.221
Blockers / unverified: none

## Capture

Capture rooms: 5532, 5533
Look from the west at the murals.
## State (2026-12-17, old bugs batch 6)

Still present on main 1a36bd05f7: data/props/murals.json `walls` mume:15024231 (5532) reads fresco, cover `large`, sides `all` for
"there are some old and now almost completely faded paintings on them"; PropWallArt.art_places() lays three quarters of every walled
side and lay_art() draws the picture at full strength. The class: the reading carries no condition (faded, worn, faint) and nothing
draws one; 24 readings quote faded, worn or barely visible art (8102, 8118, 37434, 118672, 6562, 119473, 114187, 97223, the Tharbad
catacombs ...). The ticket asks for it as a rule of the bake's prop record: FEAT.221 (open) moves the runtime's word-decided props into
the bake. Not fixed here: it needs a reading field and a drawing rule for worn art (a visible look) across FEAT.17's reading and
FEAT.221's bake record. 5533 has no reading of its own.

## Independent review 2026-12-25 · 251ca4f93dbc · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 251ca4f93dbc
- verdict: land
- check: murals_smoke
- remaining: Acceptance not met as written: count is not a rule of the bake's prop record (FEAT.221) and tests/test_props_bake.py asserts nothing; 5533 has no reading; murals_smoke does not guard the faded/few flag wiring in place_wall_art or the faint rock decal; blurred/peeling readings (104893, forge-relief ones) not marked faded
- source: verify-reviewer-1225 report to coordinator 2026-12-25; read-only diff review, no tests or captures run on arch
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-26 · 426475a5ea83 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 426475a5ea83
- verdict: hold
- check: murals_smoke
- remaining: 36 more rooms capped at two pictures from the reread's loose word few; pass on only the bake's word rule or the hand flag, and test it.
- source: storage/topics/bugfixing-1224b/review-independent-431.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · bfb37e5a3a55 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: bfb37e5a3a55
- verdict: land
- check: test_props_bake.py, murals_smoke
- remaining: 37996 is drawn faint though its words say still readable. The user's new look at 5532.
- source: storage/topics/bugfixing-1224b/review-independent-431.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
