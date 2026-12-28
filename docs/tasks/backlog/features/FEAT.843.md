---
id: "FEAT.843"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House Kit Grey Havens"
verification: {"visual": "Havens gables and trim fit their roofs and leave doors clear"}
topic_plan: "self"
fast_check: "tests/test_elven_dress.py"
deep_check: "Regenerate roofs and check miniature inputs and street views"
review: {"reviewer": "Codex review", "model": "Codex", "day": "2026-12-28", "sha": "270d8b31de01", "verdict": "land", "check": ["test_elven_dress.py", "test_havens_small_landmarks.py"], "remaining": "Tests and two views. Later changes include slim eaves, glazed roof cost classification, gallery checks and stand-ins.", "source": "Independent review and second pre-Godot review, storage/readings/havens843/review.md and second.md", "topic": {}, "recorded_by": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"}
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "House Kit Grey Havens"]
stage: "handed-over"
branch: "feat/havens-elven-detail-1228"
worktree: "mume3d-havens-detail-1228"
stage_note: "Coordinator accepted dd54b1daab into post-nb4 non-bake queue (437205cda942), merged gate to check fresh world. Rented gate only found_fresh_smoke and small_town_smoke (117690) red. Two Havens views queued."
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "House Kit Grey Havens", "machine": "archalpha", "worktree": "mume3d-havens-detail-1228", "branch": "feat/havens-elven-detail-1228", "started": "2026-12-28T01:38:13Z"}
---

# FEAT.843 — Grey Havens houses wear a coastal version of Rivendell's elven ornament
## Goal and scope

User, 2026-12-28, House Kit Grey Havens

> Do the same work as House kit session with rivendell, but apply to grey havens. Use the same, but adjusted elven kit. Add detail etc
>
> Ask the session for manual and advices.

Apply the shared Rivendell ornament rules (FEAT.766) to the Havens. Preserve ADR 0548 and wall.wears in bake/room_rules/room_facts/wear.py. See the house kit track plan.

## Acceptance

- Give Havens houses varied, stable elven roof and gable details in local materials. Retain the gentle profile, coverings, wave-carved walls and clear observatory.
- Keep doors clear and hidden ways indistinguishable from absent ones. Preserve Rivendell and other towns.
- Check the result at street level and across roofs.

## Validation

Capture rooms: 1634 1763

Check tests/test_elven_dress.py, roof generation and the connected miniature inputs. Review the first views before landing.

## Decisions and evidence

House kit asked on the board in f5ffa1840999. Local references include the marble house mm:108331 and star-silver portico mume:14431843.

## Handoff / resume

Implementation in progress. Test machine reserved for nb4.

## Note 2026-12-28

User, 28 December: I am off to sleep, make decisions yourself. Push this topic. Proceed through verification and handoff autonomously. No live play.

## Independent review 2026-12-28 · 270d8b31de01 · Codex review

- reviewer: Codex review
- model: Codex
- day: 2026-12-28
- sha: 270d8b31de01
- verdict: land
- check: test_elven_dress.py, test_havens_small_landmarks.py
- remaining: Tests and two views. Later changes include slim eaves, glazed roof cost classification, gallery checks and stand-ins.
- source: Independent review and second pre-Godot review, storage/readings/havens843/review.md and second.md
- recorded_by: 01a2ba48-15a0-7892-b09f-ea0ded9eaa7f
