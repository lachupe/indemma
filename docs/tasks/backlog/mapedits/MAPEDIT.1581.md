---
id: "MAPEDIT.1581"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"
verification: {"visual": "Clear narrow streets, fitted windows, grounded trees and connected tower approach"}
topic_plan: "self"
fast_check: "Check street fit and watchtower geometry"
deep_check: "Compare street views with nb5"
review: {"reviewer": "Codex fitreview and fitsecond", "model": "Codex", "day": "2026-12-28", "sha": "c24c1c90b2c3", "verdict": "land", "check": ["lane_bend_smoke", "kit_stair_smoke", "test_wall_wear.py", "test_havens_open_walls.py"], "remaining": "Check applied wall fields and verify rendered fronts after shared bake.", "source": "Two static reviews of code and map specification. storage/readings/havens-fit/review.md and second.md.", "topic": {}, "recorded_by": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"}
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"]
stage: "handed-over"
branch: "feat/havens-street-fit-1228"
worktree: "mume3d-havens-fit-1228"
stage_note: "feat/havens-street-fit-1228 @ f644639eb4, landing gate passed 1834 s, submitted for next bake with ten runtime views checked."
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "machine": "archalpha", "worktree": "mume3d-havens-fit-1228", "branch": "feat/havens-street-fit-1228", "started": "2026-12-28T15:31:44Z"}
---

# MAPEDIT.1581 — Grey Havens street fit, windows, Valinor stair and tree clearances

## Request

User on 28 December 2026 after the nb5 street review. “Please go on and fix these issues in both towns. Narrow Well Passage, add windows and detail to the blank facades, fix the staircase and tree roots. Leave props for the next pass. Make decisions yourself and push this topic.”

## Acceptance

- Harlond 1670 has a 5 m wide strip. Bring its walls closer towards an arm span while preserving both exits. Give the long blank walls facing Crab Alley and Ropemaker’s Street residential windows and architectural detail. Vary repeated fronts in Forlond. Keep the existing Elven kit.
- Connect the existing spiral at Valinor Street 1642 visually to the wall and Watchtower 1703, with both directions still usable.
- Preserve shade and pull exposed roots off the travel line in Crab Lane and Shaded Lane. Do not add furnishings or introduce the withdrawn models.

## Validation

Capture rooms: 1670, 1688, 1657, 1615, 1643, 1642, 1703, 1684, 1775, 1759, 1746, 1744

Compare against the 12 views in the knowledge study street-review directory. Measure narrow clearances and staircase continuity. Check neighbouring rooms.

## Handoff / resume

Codex owns feat/havens-street-fit-1228.

## Independent review 2026-12-28 · c24c1c90b2c3 · Codex fitreview and fitsecond

- reviewer: Codex fitreview and fitsecond
- model: Codex
- day: 2026-12-28
- sha: c24c1c90b2c3
- verdict: land
- check: lane_bend_smoke, kit_stair_smoke, test_wall_wear.py, test_havens_open_walls.py
- remaining: Check applied wall fields and verify rendered fronts after shared bake.
- source: Two static reviews of code and map specification. storage/readings/havens-fit/review.md and second.md.
- recorded_by: 01a2ba48-15a0-7892-b09f-ea0ded9eaa7f

## Note 2026-12-28

Applied reviewed fields only, 0 drift, 0 lost or clashing lines, broken exits or unbound spaces. Verified 10 rendered views at c24c1c90b2 using nb5, including 1670, 1642/1703 and 1684/1759. Checked map application at f644639eb4. Remaining check after shared bake is street fronts at 1615, 1657, 1688, 1744/5 and 1767.

## Note 2026-12-28

Resume plan landed on indemma-knowledge main @ 0d413a5 studies/grey-havens-2026-12-28/follow-up.md and post-bake.views (23 cameras). Coordinator accepted both branches via 770b517e04aa / 2bd1c7efc942. Disk space may delay. Check baked main includes f644639eb4 and 748e698f84, warm_kinds_smoke green, then take one street-level series and show the user. No new spend or duplicate bake.

## Note 2026-12-28

Merged 53af619a02 and house-kit-bake-1228e in c4252dcf98. Both stair smoke suites retained and reviewed twice. Gate passed 713 s with test_havens_small_landmarks needing bake. Sent a48cae2afb18 at 23:11:54, before 23:15 cutoff. Check this revision instead of old f644639eb4.

## Note 2026-12-28

Final handoff 9b82fa0c6d5f at 23:42 replaces a48cae2afb18. Tip 29522c7dcd includes 114d9c226d and acb377a72b, clean merge with 748e698f84. Gate passed 525 s, test_havens_small_landmarks awaits bake.

## Note 2026-12-29

nb10 00cbffb4b0 landed street fixes and props. Baked audit found all 36 legacy pieces inside 17870 alone. Follow-up ec62abf7ca, 2 reviews, no drift and gate passed in 411s, handed to coordinator. After next bake verify side_pieces.bin has zero legacy paths and inspect vault/foyer/observatory.

## Note 2026-12-29

User: Harlond, well passage. The building does no sit straight on ita base. The wall has great surface, but would an elven wall have it? And yes, it lacks detail, elven detail. Follow-up to landed nb10, check bay footing, stone and Elven window trim at street level.

## Note 2026-12-29

Well Passage runtime correction 081588d8ce passed gate, handover check, two reviews and six eye-level captures. Sent to coordinator separately from the vault. Knowledge main 045fd1d, studies/grey-havens-2026-12-28/well-passage/index.html.

## Note 2026-12-29

Follow-up after approved Well Passage. User: Looks better. Please go over both Harlond and Forlond and apply the same treatment to the rest of the elven kit. Add variation and detail, especially in Crab Alley. Make decisions yourself and push this topic. Align with the house kit session, as it does the same for rivendell. Agreed local coastal identity and building-scale variation via board 4a60f9c7bf92, de7312c0e291. Preserve widths and openings.

## Note 2026-12-29

2026-12-29 coastal pass on feat/havens-carving-1229 @59747acaa7 includes pending Well Passage 081588d8ce, fixes its shader warm declarations and merges 146bda4fbd. Reviewers carvecheck and carvefresh passed static geometry, frame and material isolation, combined laid-row rendering and shader warm-up. 51 Python tests passed including tests.test_warm_declared. 231 candidate wall edges across 172 Grey Havens rooms before filtering. Street captures and gate in progress. User asks that independent work always proceed during import and capture queues.

## Note 2026-12-29

First pass showed repeated large dark outlines at street height. Superseded both feat/havens-carving-1229 and feat/havens-well-1229 with cumulative feat/havens-silver-1229 @a3d8d4d52e. Two reviewers checked refined pattern, original Well Passage retained, narrow outlines with open central stone for relief. Captures 14 + 8, refreshing two Forlond views after an incomplete import cache. No bake for this runtime branch. Send only silver for landing.

## Note 2026-12-29

Handed over via b4d2e0ec537d to coordinator, feat/havens-silver-1229 @ a3d8d4d52e164e5d4fe93713fd318b97a3a20444 remote verified. Gate PASSED in 2714s, 5 of 5 uncached, 12 Python modules, handover check OK. Knowledge e824987 coastal-kit/index.html has 8 final street views, refreshed interiors show clothing rail. Next shared bake check vault and relief separately.

## Note 2026-12-29

User: Please make sure this lands. After the bake check the vault wall and marble relief, go over both towns at street level again and show me screenshots. Fix any outstanding issues. Await release containing silver, vault and inlay changes, verify world and capture both towns together.
