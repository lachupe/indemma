---
id: "FEAT.851"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"
verification: {"visual": "Both harbours show distinct trades with routes open"}
topic_plan: "self"
fast_check: "Check placement ids, models and clearances at both harbours"
deep_check: "Inspect visible furnishings against room texts and new street plate after shared bake"
review: {"reviewer": "Codex propsreview and propssecond", "model": "Codex", "day": "2026-12-28", "sha": "597971b91d9a", "verdict": "land", "check": ["test_harlond_landmarks.py"], "remaining": "Check new furnishings and stairs in rooms after shared bake.", "source": "storage/readings/havensprops/review.md and second.md, independent static reviews", "topic": {}, "recorded_by": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"}
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"]
stage: "handed-over"
branch: "feat/havens-replacement-review-1229"
worktree: "mume3d-havens-replacement-1229"
stage_note: "64 Grey Havens placements reviewed, store props 74bbe37e. Awaiting gate and bake, then 12 street views."
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "machine": "archalpha", "worktree": "mume3d-havens-replacement-1229", "branch": "feat/havens-replacement-review-1229", "started": "2026-12-29T20:11:36Z"}
---

# FEAT.851 — Furnish special buildings and trades in Harlond and Forlond
## Goal and scope

User on 28 December 2026 requested “Please go on and implement the special buildings and unique props from the study. Add detail to both Harlond and Forlond. Make decisions yourself and push this topic.”

Follow studies/grey-havens-2026-12-28 in indemma-knowledge. Preserve MAPEDIT.1579 street layout and FEAT.843 galleries. Use the existing prop catalogue and room readings. The bridge catalogue lists benches but the actual plank span has none. Keep its western sightline and centre free.

## Acceptance

- Distinguish the two markets and two tailors, supply and fishing trades, lab, pipe lounge, private study, tower and bridge through furnishings specific to their rooms.
- Preserve doors, walks and stairs, existing unique details and open quay space. No permanent cargo that depends on a visiting ship.

## Validation

Capture rooms: 1654, 1663, 1687, 1737, 1739, 1730, 1762, 1764, 1776, 101443, 17870

Inspect the rooms after the shared bake. Verify asset references, bounds and imports before handover.

## Handoff / resume

Codex owns the branch feat/havens-props-1228. Verify with two static reviews before Godot.

## Independent review 2026-12-28 · 597971b91d9a · Codex propsreview and propssecond

- reviewer: Codex propsreview and propssecond
- model: Codex
- day: 2026-12-28
- sha: 597971b91d9a
- verdict: land
- check: test_harlond_landmarks.py
- remaining: Check new furnishings and stairs in rooms after shared bake.
- source: storage/readings/havensprops/review.md and second.md, independent static reviews
- recorded_by: 01a2ba48-15a0-7892-b09f-ea0ded9eaa7f

## Note 2026-12-28

Two reviews at 597971b91d. Godot imports and 13 stand-ins at c9ce127f00. All 15 focused landmarks and 65 overlay/props tests pass. 18 placements in 12 rooms, bridge clearance 0.38 m to rail. No duplicate supply poles or permanent visiting cargo. Decorative north marble only, no false route. Knowledge study/havens-streets-1228 at cfefacf includes preview. Check after shared bake.

## Note 2026-12-28

User rejected procedural style: ‘This is not our style at all.’ Hold 597971b91d/c9ce127f00. User approves two pilot models for 30 Meshy credits total, TripoAI reference images. Harlond fish market and Forlond pipe cabinet. Review before more.

## Note 2026-12-28

WITHDRAWN per style review. Verified all 13 GLBs absent on nb5 e8382d4ca2, streets remain. Do not reapply original furnishings. Two pilots at feat/havens-pilots-1228 40239b5e10, TripoAI 20 and Meshy 30 credits spent. Fish counter candidate, cabinet rejected due crown gap and fused stems. Neither installed. Private study 6681ab5. Further spending requires approval.

## Note 2026-12-28

User review: “First is ok, second looks twisted and smeared.” Fish counter accepted visually. Cabinet rejected. Raw Meshy outputs 2769 and 2326 triangles, both textures 2048 square, no local remesh or resize.

## Note 2026-12-28

User: ‘Lets add props as next step. Land what you have sofar. Just check for consistency and stylistic fit’. Props deferred. Reviewed pilot records at 40239b5e10 passed gate in 50s, sent for non-bake package. Do not reinstate the old furnishings branch. Reviewed Harlond and Forlond architecture views and 44 roof records, 26 rooms and shop space matched in nb5.

## Note 2026-12-28

User: Approve up to 180 Meshy credits, zero paid Tripo credits. 12 props, reuse approved fish counter. Show models before placement.

## Note 2026-12-28

User: Looks good. Fix the clothing rail, place the props in both towns and show me street level screenshots after the bake. Make decisions yourself and push this topic. Supersedes placement hold.

## Note 2026-12-28

Approved models installed, 13 hooks physically verified on the clothing rail. Branch feat/havens-prop-review-1228 @ 748e698f84, store 0968158534cf. Reviews and capture plan in storage/readings/havens-batch. 72 focused tests, gate passed 139 s with warm_kinds_smoke deferred for bake. Sent to Bake 03504254bf5a. Await baked revision and capture views.txt. Check backing on 1761.

## Note 2026-12-28

Resume plan landed on indemma-knowledge main @ 0d413a5 studies/grey-havens-2026-12-28/follow-up.md and post-bake.views (23 cameras). Coordinator accepted both branches via 770b517e04aa / 2bd1c7efc942. Disk space may delay. Check baked main includes f644639eb4 and 748e698f84, warm_kinds_smoke green, then take one street-level series and show the user. No new spend or duplicate bake.

## Note 2026-12-29

Landed 00cbffb4b0 with props and street fixes. warm_kinds_smoke and 24 landmark checks passed. Private knowledge main 9ff6a53 nb10.md contains 27 views. Forlond 1761 relief buried. Corrected source in 3463e95282, gate passed 92s. Recheck after next bake. Shipped look in rooms.json.gz still has 0.116 so existing baked data cannot show new offset.

## Note 2026-12-29

User requests 32 replacement models and review before placement. Approved up to 450 Meshy credits at 15 each, free references via TripoAI board. User: Approved, but also try to get proper quality. The images above look somewhat smeary. No straight lines. Review geometry and textures, no placement until shown.

## Note 2026-12-29

User correction: It is not acceptance criteria. Its just this models are somehow not really nice. I might be wording this wrondly. Use overall visual judgment against approved fish counter, no straightness test.

## Note 2026-12-29

User approved the 32 replacements. Repair rig and webs, install in both towns, hand over for bake, verify and show street views. Supersedes review-only hold.

## Note 2026-12-29

2026-12-29 review pass FEAT.851 on 2c30ac428a. Fitted 32 models, 64 instances in 26 rooms. Three nets, shrouds, dew on three webs, measured wall offsets. Tests test_havens_details and Harlond and Forlond suites passed. Static reviews and post-bake capture file street.txt in storage/readings/havens-replace. Import then gate then Bake.

## Note 2026-12-29

Rented release for 1a076b3638 verified 23494 files, bad 0. Added regression checks for opacity, emission, double-sided webs and rig. Imported on rental, archive sync succeeded. Three legacy generator byte-test failures reproduced identically on rented unchanged main 4d478bd92e, these tests were green on Arch.

## Note 2026-12-30

User 30 Dec “Use the house kit worker sessions for all implementations. Give it full and strict execution plans, review its work. You are the architect!” House Kit partner 85466093 implemented test and material fixes 9e65b824da and 4f206aac0a under written plans, reviewed and merged. Final remote 0e7a4eaacb52d1fd60f9f047ee84d0cee9ed0879 passed landing gate 132s, all 3 Godot and 42 Python modules. Hand-over check passed, sent to Bake 5de9d59cdc29. After shared bake run storage/readings/havens-replace/check-bake.py and shoot.sh from synced worktree, inspect rig, webs, streets and both harbours. Earlier arch30 views verify architecture only.
