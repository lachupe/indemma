---
id: "FIX.464"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "4c38177487ae 2026-12-04"
stage: "shots"
branch: "fix/lane1-small"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.464 on a main checkout with a Godot slot"
prove_by: "goto_smoke,mgoto_smoke"
---

# FIX.464 — mgoto view-only travel keeps the current room's panel and draws its people in the viewed room
## Goal and scope

Live check 2026-11-12: `mgoto 1` (view only, nothing sent) took the view to Kizdin Crafts, but the room panel kept
the inn's lines (innkeeper, mule, scholar, board, fireplace) and the inn's people were drawn standing in Kizdin
Crafts. Evidence: storage-notes/live-checks-2026-11-12/ (arch, the ThinkPad live checks with Idwar on main 223cde48a) 13-mgoto1.png, 14-look-after-mgoto.png.

Owned: src/runtime/app/navigator.gd (body_observed(), show_observed(), take_room), session_controller.gd
(show_body, update_body_look), map_explorer.gd (refresh_present), tests/mgoto_smoke.gd.

## Acceptance

- In a live game a body sent by the view alone (mgoto, the room search, an explorer step: an unconfirmed spirit)
  draws and lists nobody and nothing there; the panel says "Nothing observed here: your body is elsewhere."; name,
  description and exits of the viewed room show as usual.
- What MUME told is kept, hidden, and shows again once MMapper confirms a room, with no new word from MUME.

## Validation

tests/mgoto_smoke.gd (tier map) in-game part; live re-check: `mgoto 1` from the inn, then `look`.

## Decisions and evidence

- Cause: request_room() moves body_room for a view-only travel; the crowd is placed in body_room and the panel lists
  room_chars whenever current == body_room, so the inn's people went with the view. mgoto's design (FIX.48,
  Navigator.goto_command) already said "the view only"; nothing gated the observed state on MMapper's confirmation.
- Decided by Fable, 2026-11-12: one gate, Navigator.body_observed() (the body is MMapper's word, or no character can
  be in the game: free travel, offline, or MMapper not yet saying MUME is connected, as with the tests' stand-in link), read by the panel (refresh_present) and the scene (show_observed); hidden, not forgotten; the ground
  list is not cleared by an unobserved move.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/lane1-small (record only)
Implemented: already on main since 615ec82b7 (2026-11-12), carried in the fresh history (aed458f61): one gate,
Navigator.body_observed() (the body is MMapper's word, or no character can be in the game), read by the room panel
(MapExplorer.refresh_present(): "Nothing observed here: your body is elsewhere.", InfoBar.NOT_OBSERVED) and the scene
(Navigator.show_observed(): the occupants and the ground's objects hidden); stand() clears the ground list only where
the body is observed. The view travel (#goto, which mgoto became; the room search; an explorer step) goes through
request_room() and so through the gate. No second source: the panel and the crowd read the same gate.
Validation: tests/goto_smoke.gd's in-game part (with the map): the viewed room draws and lists nobody, the people told
are kept, nothing is sent to MUME, and MMapper's next position shows them again with no new word from MUME. Run alone
2026-12-03 on fix/lane1-small.
Next action: land; then the live re-check (`#goto 1` from the inn, then `look`) at the next live session with the user.
Blockers / unverified: no live test tonight (no live tests with the character while the user is away); the record
went back to the pool only because no `Fixes:` trailer ever named it (FIX.791).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `live` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 615ec82b7 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)
- its live check is still to do: landed on main: 615ec82b7 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)
