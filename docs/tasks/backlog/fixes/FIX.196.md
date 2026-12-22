---
id: "FIX.196"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.196"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.196 — room_card_smoke red on main: Description in the room shows no words
## Goal and scope

`tests/room_card_smoke.gd` (fast tier, no map) red on main: in the fast-tier runs on edf756540 (2026-10-15, aza desktop,
`tests/run_all.sh --tier=fast`) and alone on 414237e1e (room_card: see below):

```
ERROR: Description in the room puts the words in the flow under the name, over the lists, which stay: [P: (10.0, 145.0), S: (495.0, 0.0)]
```

Log: `/home/aza/mume/storage/long-edf756540/base-fast/room_card_smoke.log`. Package fast-hud of mume-da, branch `mume-da/fast-reds`.

## Acceptance

- room_card_smoke green on main, its expectation updated with the superseding commit cited or the code fixed; no check weakened
  without the commit that superseded it.

## Validation

`./run.sh --headless --script tests/room_card_smoke.gd`; `tools/quick_gate.sh` with the package's six tests at handoff.

## Decisions and evidence

- Closed 2026-10-25 by test: room_card_smoke (Description in the room puts the words in the flow under the name, over the lists), fast tier passed on 9bbb62649.

**Bisect** (git bisect run --first-parent from 2eec44c91 (2026-10-09, the fast tier green on the aza desktop) to 414237e1e, matching the test's own failure line, each step run alone (`./run.sh --headless --script tests/<name>.gd`, nice 19)): red in both fast-tier runs on edf756540 (shared Godot, 6 jobs), green alone by luck of a later layout. With the
three frames after the toggle as plain `await process_frame` it fails every time (description text '' at width 495).
With that variant: `d72b5597c^` green, `d72b5597c` red. d72b5597c (FEAT.27: the room card's title line, an
80-character card) reached main's first parent through `d5a6ad832` (a merge of main into opencode/fix-148).

**Real bug.** Since FEAT.27 `InfoBar._refresh_description()` cuts the words to the description's own width
(`RoomList.fit_words`). Toggled on from hidden, the label is 0 wide at that moment, so the words were cut to nothing,
and nothing cut them again once the column gave it its width: View › Room description could show an empty line until
the next layout (another room, a resize).

**Fix:** src/runtime/hud/info_bar.gd: the description's `resized` signal cuts the words again when its width differs from the width
they were last cut for (`_description_cut_width`); a height change from fit_content does not loop. The test is
unchanged (its check already asks for the whole words and a height).

## Handoff / resume

Recheck 2026-10-15 (claude/hud-stats-room-card, FEAT.27 leftovers on top of main 82ed0e2cd): room_card_smoke green
alone (145 checks), its description check unchanged; the title-line and Details changes do not touch
`_refresh_description()`. Still unverified on screen.

Updated: 2026-10-15 Europe/Berlin
Commit: 620db5ed3 on mume-da/fast-reds
Implemented: code fix; see Fix above
Validation: before: red in the shared tier; the frame-exact variant red every time; after: green alone (139 checks) and the frame-exact variant green (text whole after one frame)
Next action: look on screen: tick View › Room description in a room and see its words appear at once under the name (and cut with an ellipsis at the 80-character width)
Blockers / unverified: on screen; the shared tier not rerun here (not allowed in this package)
Proposed TODO / changelog text: Room card: ticking View › Room description shows the words at once; since FEAT.27 (d72b5597c) they were cut to the label's width while it was still 0 wide and stayed empty until another layout. Unverified: on screen.
