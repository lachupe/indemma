---
id: "FIX.1536"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["bd7daf15984b6efde911a4b98b24f72e"]
verification: {"visual": "From 146 looking south no stone arch stands before the city and the miniature faces 146"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Pictures from 146 south and 1122 west"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1536 — Forlond north gate: the archway and the small city icon behind it are broken (146)
## Goal and scope

Request: the user in play, 2026-12-22: "Gotta fix this archway and small city icon behind it#"
Outcome: the gate at 146 reads as the city gate and the city icon behind it fits it.
Depends on: not analysed yet
Constraints: not analysed yet

Fact and owner: not analysed yet

## Acceptance

- the gate at 146 reads as the city gate and the city icon behind it fits it.

## Validation

A picture from 146 looking south shows no stone arch before the city and a miniature with a wall and gate facing 146 (the miniature is FEAT.691); also from 1122 looking west; tests: not named, not decided.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume
Half cured: the archway is already fixed and landed (24fa6087f1, c0ce175b34, v0.3.1); the small city icon (grey toy city) goes with the city miniatures (FEAT.691).

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request

The user in play, 2026-12-22, version 0.3.0, at Before the North Gate of Forlond (146), verbatim: "Gotta fix this archway and small city icon behind it#"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| bd7daf15984b6efde911a4b98b24f72e | 146 | Gotta fix this archway and small city icon behind it# | <keep>/finds/request-pictures/bd7daf15984b6efde911a4b98b24f72e.webp |

Capture rooms: 146

Done when: the gate at 146 reads as the city gate and the city icon behind it fits it.

## Note 2026-12-24

Checked 2026-12-24 at main 719a9e54b3, no code change. Archway: already fixed and landed (24fa6087f1, c0ce175b34, in tag v0.3.1; a town front is built without an arch, building_front.gd). The request's picture (12-22, 0.3.0) shows that lone arch. Small city icon behind it: the one bought elven town model standing for space:the-grey-havens at 146 south; it belongs to the city miniatures' work (FEAT.691, branch feat/city-miniatures-1224; house-kit-track.md lists Grey Havens as still on one bought model), so it is not touched here. That half is not done. Unrun: no Godot, tests, gate or screenshots. A picture from 146 looking south must show no stone arch before the city, and a miniature with a wall and gate facing 146. Pickup was refused (no verification route set), so the ticket was not picked up.

## After the bake nb1233, 2026-12-24

Not cured from outside: from 146 looking south and from 1122 looking west the game shows a dark grey toy city, not white walls with an iron gate. From inside (1752 north) the gate is right: white stone, oak doors. The rest is the far model of the Havens' towns, which goes with the town miniatures (FEAT.691). Pictures g146-eyes-gate.png, g1122-eyes-west.png, g1752-eyes-north.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/.

## The user on the miniature's place, 2026-12-27

The user, on an older main: "the miniature looks a bit off. It is placed in one room, but too far from the gate. Shall it take more space? Shall the terrain be adjusted?" Checked on feat/towns-dense-1226 @ 01feb326df (storage/miniatures-1226/forlond/sheet.png): the rebuilt Forlond has the same fault, and Harlond at 1122 too: a dark square plate with its own painted water. Cause: the model is 10.7 wide in the middle of a 16-unit cell. Map rooms: none in 50..53,-76..-79. Dry fit: a bed on 50..51,-76..-77 is laid (its 15-unit size; a 30-unit model not tried); the present bed moved north is refused (R4, cell 50,-75). Proposed, not decided: about 2 x 2 cells, gate at 146's south side with the trail to it, no plate, the south side on the gulf. Needs a new model size and a bake.

## Decided, 2026-12-27

The user chose the bigger Havens joined to gate and sea; made on feat/havens-bigger-1227.

## Bigger Havens built, 2026-12-27

feat/havens-bigger-1227 @ fb5de40236: Forlond on 2 x 2 cells (24.3 x 28.9), Harlond in its cell but 18.2 x 15.5, gates at 146 and 1122, no plate, quays in the real sea; dry fit lays both, 66 Python tests green on arch. In review; no bake, not seen in the game. Pictures storage/miniatures-1226/havens-bigger/out/comparison.png.

## Review of the bigger Havens, 2026-12-27

Independent review of fb5de40236: go for a trial bake; before landing (1) Forlond's outer gate iron, as 146 says, not oak; (2) foundations at the south and west edge down to the sea floor (up to 0.75 units of air under the south-west tower); (3) the game closes grass only on the portal's cell, so grass may stand in two of Forlond's cells. To look at in the trial: cave mouth 104383 south against Harlond's quay, no path to Forlond's gate, dry strip under Harlond's lighthouse. Merge way with feat/towns-dense-1226: revert f2047fa9e4 first, then merge. Report: storage/miniatures-1226/havens-bigger/review.md. Fixes in work.

## Review fixes made, 2026-12-27

feat/havens-bigger-1227 @ 077471d01f: Forlond's gate iron outside and oak inside, all foundations down to the sea floor, no grass through the two Havens (new piece flag gem.bare, cover_settle.gd; other gems unchanged). Python tests green on arch except test_fact_owners, whose one entry (rivendell_halls.py) is fixed on feat/towns-dense-1226. cover_plan_smoke queued (arch job havens-cover-1227). Not baked. Tharbad could take the same flag (paved, 496 square units open): not decided.

## Grass test green, 2026-12-27

cover_plan_smoke on feat/havens-bigger-1227 @ 077471d01f: ok, 12,249 checks (arch job havens-cover-1227), with the new check_bare_beds. All three review fixes are now tested. Left: trial bake and pictures, only on the user's yes; then the user's look, the merge with the other towns (revert f2047fa9e4 first), gate, hand-over.

## House kit check 2026-12-30

Fixes c0ce175b34 and 077471d01f are on main. Forlond stands with its town gate at 146 south; no arch stands alone in tonight's world. Read from the baked data, no new picture.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
