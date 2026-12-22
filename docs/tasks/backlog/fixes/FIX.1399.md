---
id: "FIX.1399"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "key_hints_smoke over a full fight band at 1920x1080 and 1280x720: no two hints overlap, every icon button named with its current key"}
topic_plan: "self"
fast_check: "tests/key_hints_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
worker_size: "medium"
landed: "851e7c077f52 2026-12-22"
landed_work: "9a821e1bf092"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI", "UX & UI track session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
review: {"reviewer": "fresh reviewer agent (indemma-reviewer), read the change after the first review", "model": "sonnet", "day": "2026-12-22", "sha": "9a821e1bf092", "verdict": "land", "check": ["key_hints_smoke", "test_hud_style_contract.py"], "source": "side-session notes, review-deltas-1222.md, 2026-12-22", "landed": "851e7c077f52 2026-12-22", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
closed: "2026-12-22"
---

# FIX.1399 — Key hints on Alt never overlap, and the lower right's icon buttons have names
## Goal and scope

Request: the user, 2026-12-21, on the UX review:
```
* The 12 icons at lower right have no labels.
* The hold-Alt key hints overlap each other.
Yes, correct, noticed too
```
Outcome: every hint readable while Alt is held, and the lower right's icon buttons say what they are. Today KeyHints.place() only steps a bubble upwards, so bubbles pile over the fight bar; SystemButtons give no KeyHints hint at all, only a tooltip.
Constraints: ADR 0115 and 0226 (no explanatory tooltips in play), ADR 0117.

## Acceptance

- With Alt held in a fight no two hints overlap and none covers another control's words.
- Each icon button shows its name and its current key with Alt held.

## Validation

- Test: key_hints_smoke over a full fight band.
- Picture: hold Alt in a fight, 1920x1080 and 1280x720.

## Decisions and evidence

- Pictures of the fault: <storage>/topics/ux-review-1221/fight/.

## Handoff / resume

Updated: 2026-12-21 (CET)
Commit: none
Implemented: nothing yet
Next action: design the placement, then build

## Built and reviewed, 2026-12-22

fix/alt-hints-1222 @ b037cae241, on fix/slot-keys-1221 (lands after FIX.1397). One layout for all hints; icons named with their current key; a hint keeps its place in a fight; the newest three log lines stay clear (decided by the UX session, the user may change it). Fresh review: HOLD on b4c3f800b7, its three findings fixed in b037cae241. Not run in Godot yet; seven smokes queued. Open: the time of the first show, and a picture of a fight with Alt held for the user.

## Before landing 2026-12-22

The first show of the hints is estimated at 8 to 25 ms on the desktop, 15 to 50 ms on a middling machine, at every Alt hold: spread place() over frames, about 2 ms each. Then rebase on fix/slot-keys-1221 and test again.

## Finished in code 2026-12-22

fix/alt-hints-1222 @ e0f49d2219 on fix/slot-keys-1221 feff8d1d32 (lands after FIX.1397). The layout is spread over frames, at most 20,000 rectangle tests each; all bubbles show together when it is ready; a second hold reuses it. The new part never compiled or run. Next: fresh look, tests, a picture of a fight with Alt held for the user before it lands.

## Second look 2026-12-22

Fix first (<storage>/topics/ux-review-1221/review-1399b.md): under 20 frames a second the layout can restart for ever in a fight, so the hints never show. It will restart at most once. Four capture tools must finish the layout before a picture.

## Repaired 2026-12-22

fix/alt-hints-1222 @ 965b6ca351: a layout restarts at most once and then finishes; running seconds change the words in place without a new search. Model: 66 hints are up 0.22 s after the hold at 60 frames a second, 1.13 s at 15. KeyHints.settle() finishes the layout before a capture tool's picture. Tests queued, logs in <storage>/topics/ux-review-1221/tests-1399/. Then one picture of a fight with Alt held for the user, before landing.

## Note 2026-12-22

Ready for the user's look: fix/alt-hints-1222 @ 851e7c077f5250c52f92382268b8a013cf75c602, pushed, 13 smokes green; waits for four pictures (fight, Alt up and down, 1920x1080 and 1280x720), then for the user, and lands after FIX.1397.

## Note 2026-12-22

Branch tip fix/alt-hints-1222 @ 70be6af995 (one tool commit after the tested 851e7c077f: hud_capture takes --size with --fight). Pictures: job ux-pictures, output in <storage>/topics/ux-review-1221/pictures/alt-1920x1080 and alt-1280x720 (bottom-bars-fight without Alt, bottom-bars-fight-hints with Alt). Lands only after the user's look, and after fix/slot-keys-1221, on which it stands.

## Pictures paused 2026-12-22

The coordinator, 09:47: the user said "skip more screenshots for now", so job ux-pictures is taken out of the queue until the user asks. FIX.1399: the 1920x1080 pair exists and was sent to the user (pictures/alt-1920x1080), judged clean by this session: no overlap, all 12 icons named; 1280x720 is missing. FEAT.725: no picture yet. Both still wait for the user before landing.

## Correction 2026-12-22

Both picture sets exist: 1920x1080 and 1280x720 (<storage>/topics/ux-review-1221/pictures/). The note above said 1280x720 was missing; the job had just finished it. FEAT.725 has no picture.

## The user's look 2026-12-22

The user, 2026-12-22, asked "Can the Alt key hints land (FIX.1399)?" with the four pictures (a fight at 1920x1080 and 1280x720, without and with Alt): "Yes, land them". Relayed by the session "Wrapping up", which asked. The hold is lifted. It lands after fix/slot-keys-1221 (FIX.1397) is on main.

## Independent review 2026-12-22 · 70be6af995b7 · fresh reviewer agent (indemma-reviewer)

- reviewer: fresh reviewer agent (indemma-reviewer)
- model: opus
- day: 2026-12-22
- sha: 70be6af995b7
- verdict: land
- check: key_hints_smoke
- source: side-session notes, review-alt-hints-1222.md, 2026-12-22
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5

## Reviewed 2026-12-22

LAND at 70be6af995 (fresh reviewer; key_hints_smoke proves it). Also merged into merge/client-1222, with two conflicts resolved there. To tell the user: hints may cover log lines older than the newest three and the large map; the log was empty in the pictures. The lower right has 11 icons, not 12. Low, left: the bubble of a control that leaves stays about 0.4 s; the frame cost was never measured.

## Tested in the merge 2026-12-22

merge/client-1222 @ 85f809059e holds this branch; key_hints_smoke, fight_keys_smoke, action_buttons_smoke, architecture_smoke and 13 more are green there. Next: PLEASE LAND of fix/alt-hints-1222 once FIX.1397 is on main.

## Independent review 2026-12-22 · 9a821e1bf092 · fresh reviewer agent (indemma-reviewer), read the change after the first review

- reviewer: fresh reviewer agent (indemma-reviewer), read the change after the first review
- model: sonnet
- day: 2026-12-22
- sha: 9a821e1bf092
- verdict: land
- check: key_hints_smoke, test_hud_style_contract.py
- source: side-session notes, review-deltas-1222.md, 2026-12-22
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
