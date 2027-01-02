---
id: "FIX.2437"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "door_leaf_fit_smoke: leaves open away from the body's room in both copies", "visual": "before and after pictures of a plank door, a gate and a found hidden door"}
topic_plan: "self"
fast_check: "door_leaf_fit_smoke"
deep_check: "landing gate"
landed: "c4a1403ae112 2027-01-02"
landed_work: "3eceebf18b4a"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "indemma-reviewer-large (review round 0102, fresh read-only agent)", "model": "opus", "day": "2027-01-02", "sha": "f1a7ea0554", "verdict": "land", "check": ["door_leaf_fit_smoke"], "remaining": "src/shared/rooms/active_area.gd does not keep props out of the strip where an open leaf lies; own ticket, wakes bake steps", "source": "<storage>/topics/reviews-0102/review-live-six.md", "landed": "c4a1403ae112 2027-01-02", "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad"}
stage: "live"
stage_note: "Missing to close: the rest of the work: src/shared/rooms/active_area.gd does not keep props out of the strip where an open leaf lies; own ticket, wakes bake steps \u00b7 planned: scenario \u00b7 door_leaf_fit_smoke: leaves open away from the body's room in both copies"
---

# FIX.2437 — Leaves of ordinary room doors open toward the character, not away as the rule says
## Goal and scope

Request: the rule in door_state.gd: a door opens away from the character; leaves of room doors open toward the character.
Outcome: WayObject leaves (doors between two rooms) turn away from the room the character stands in, in every copy of the door, where the leaf has room to swing. Excludes fixed leaves, gem leaves, house-model leaves, hatches.
Constraints: an unfound hidden door shows nothing new; both copies agree. Client only, no bake.

## Acceptance

- The room's side door leaves open away from the character, and both copies of one door turn the same way.
- A leaf with no room to swing keeps its default way; shut leaves look as before.

## Validation

Smoke: door_leaf_fit_smoke, way_object_smoke, door_state_smoke, doors_smoke, capture_console_smoke, way_kit_smoke. Pictures before and after.

Capture rooms: 111188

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

## Cause and way to fix

30 Dec, House kit, by code reading, not yet seen in play: door_state.gd's rule is that a door opens away from the character. WayObject.swing() calls WayLid.swing_leaves() without `away`, so the leaves it hangs always swing into their own room; from 111188 looking north both stand edge-on before the arch like two posts (storage/rented/results/main-1230-003054-423617/pics/2288.png). Hatches, up and down doors, gem gates and house-model leaves follow the rule. Way: give WayObject's leaves the same `away` from DoorState, both copies of the door; room across needs space for the leaf. Client only, no bake. After bake1230e has landed (it changes way_object.gd). Pictures before and after of a plank door, a gate and a hidden-door leaf; first visible change gets the user's look.

## Cause and way to fix

Picture tool (#doors open): a first try is commit 4b0ba3e222, taken back out of fix/2288-doorway-posts-1230; its check in capture_console_smoke fails (the door does not swing away). Redo it with the doors themselves.

## Note 2026-12-31

31 Dec: partly cured on fix/door-leaves-b-1231 @ 41a4125ce5: 1468 shutting side doors whose two faces share a frame open away from the character. Left: 456 rows with faces in two frames, 111188 north among them (two leaves taller than the arch stand before it; turned away, a trial showed no leaf at all). Stays open. Pictures: storage/topics/bugfixing-1230/w2-leaves.jpg.

## Independent review 2026-12-31 · 41a4125ce5 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 41a4125ce5
- verdict: land
- check: door_leaf_fit_smoke
- remaining: 456 different-frame shutting side door rows (including 111188 north) still keep the default swing pending user decision.
- source: <storage>/topics/bugfixing-1230/review-334.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2027-01-01

1 Jan: the 456 rows with faces in two frames are in work on fix/leaves-two-frames-0101.

## Note 2027-01-01

The user, 1 Jan 2027, shown the open double door of an arched wall whose leaves stick straight out into the room, and offered half open into the arch or folded flat against the wall: "open them fully, to the sides". So: open leaves in built walls' doorways fold back flat against the wall, on the room's side.

## Note 2027-01-01

Built: fix/leaves-flat-0101 @ 3eceebf18b, game code only, no bake step. Review 415 (c4a1403ae1): LAND once door_leaf_fit_smoke is green; also door_leaf_kits and doors smokes. Owed: those runs, pictures before and after of 111188 north, 110128 north, 102569 west. Not in scope: about 1530 doors whose two faces share a frame still open 80 degrees, away from the character. Next land bake: active_area.gd keeps the folded leaf's strip free of props.

## Note 2027-01-01

The user, 1 Jan 2027, shown before and after pictures of 111188 north, 110128 north and 102569 west with the question whether the fold-flat doors may go into the next update: "Yes, the doors as in after are good".

## Independent review 2027-01-02 · f1a7ea0554 · indemma-reviewer-large (review round 0102, fresh read-only agent)

- reviewer: indemma-reviewer-large (review round 0102, fresh read-only agent)
- model: opus
- day: 2027-01-02
- sha: f1a7ea0554
- verdict: land
- check: door_leaf_fit_smoke
- remaining: src/shared/rooms/active_area.gd does not keep props out of the strip where an open leaf lies; own ticket, wakes bake steps
- source: <storage>/topics/reviews-0102/review-live-six.md
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad
