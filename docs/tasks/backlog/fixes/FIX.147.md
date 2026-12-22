---
id: "FIX.147"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.147"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.147 — unit_frame_smoke red on main: the player's frame not clear of the minimap and the log
## Goal and scope

tests/unit_frame_smoke.gd fails on main: "clear of the minimap and the log's place, over the room panel (round 4)"
(FAIL: the player's frame, 48 checks). It fails identically on 38517b19, before FEAT.26 changed the room card and
the log's sizes, so it is older than that landing; reported by the portrait colour fix (37208e08) as failing on
unchanged main. Owned paths: the player's unit frame placement (src/hud), the test.

## Acceptance

- Find the landing that turned it red (git bisect over the HUD layout changes) and say whether the frame or the
  check is wrong; fix that, without weakening the clearance check.
- unit_frame_smoke green on main.

## Validation

./run.sh --headless --script tests/unit_frame_smoke.gd -- --map=/home/db/mume/adra.xml; the quick gate.

## Decisions and evidence

Seen 2026-10-13 by the integrator on 38517b19 and on main after 37208e08, the same failure.

2026-10-14, mume-da (aza desktop), bisected over main's first parents with `git bisect run` on the one check, from
3e685e4bd (round 4, green) to 961b9c1a4 (red):

| commit | check | subject |
|---|---|---|
| 3e685e4bd | ok | HUD round 4: the hero frame over the room panel |
| 3ac498f71 | ok | Merge mapedit28-decaying-tower |
| 17ecb32be | ok | CHANGELOG: entries before 2026-10-07 moved |
| 53e95219f | ok | Merge todo-archive (parent of the first bad) |
| b8b3b0b05 | FAIL | Arrange HUD left column and add independent room/log resizing (first bad) |
| 0ba8f3424 | FAIL | Merge ... into codex/hud-layout-resize |
| 300ff41c5 | FAIL | Organize geometry-first tasks |
| 01486d92f | FAIL | Merge origin/main into fixes-1012 |
| 961b9c1a4 | FAIL | main |

Of the check's three parts only "over the room panel" failed: on 961b9c1a4 at 1920x1080 the frame is
(8, 8) 409x113, the minimap's corner at x 1660.8, the log's top at 788.4, and `hud.info.cover` empty, the room panel at
y 129. b8b3b0b05 did that on purpose (the user: the avatar in the top-left corner, the room's information below it,
"no text cover"; docs/hud-layout-resize.md), and its own tests (hud_edges_smoke, hud_smoke) already check that nothing
covers the panel. So the check was wrong, not the frame. The fix: the clearance of the minimap and the log stays as it
was; the "over the room panel" part becomes its own check, the panel visible below the frame with its text uncovered;
the header and two messages that still described round 4's overlap say the 2026-10-11 layout. Test only; nothing
drawn changes.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Next action: none; the integrator lands mume-da/fix-147.
Blockers / unverified: none.
