---
id: "FIX.706"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "1239ca067089 2026-12-04"
stage: "user"
branch: "fix/cave-hand-ways-wide"
stage_note: "verified by shots 2026-12-07: yes: the north side of On the Edge 8594 opens straight into the Outpost's cave, with no entrance model standing at the crack, only the cave's own rock mouth (85"
---

# FIX.706 — Zaugurz crack 8594 north no longer a plain hand way (entrances_smoke: the way reads {} on main)
## Goal and scope

entrances_smoke's Zaugurz check finds no way record for 8594 north (`The crack's way, 8594 north, is a plain way in: {}`): the crack
should be the hand's plain way in (look none, by hand) of the Zaugurz Outpost, with no model at the crack. Area: the portal ways of
space Zaugurz (edges.json.gz `portals`, found.json, layout_hand).

## Acceptance

- The Zaugurz portal lists 8594 north as a plain hand way, and no model stands at the crack.
- entrances_smoke passes with the row removed from its known list.

## Validation

tools/quick_gate.sh entrances_smoke on a baked world.

## Decisions and evidence

entrances_smoke (map tier) on origin/main 2026-11-29 and on the s1129j bake: the same red; not from caves/b3-seats. Reported, not failed, in entrances_smoke (CRACK_KNOWN_TICKET) until fixed.

## Handoff / resume

Updated: 2026-12-03 (CET)
Commit: branch fix/cave-hand-ways-wide (its FIX.706 commit)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: Cause: no hand way was lost: MAPEDIT.1311 (the user, 2026-11-28, at 8594: "add this room to the insance 1n") put On the Edge 8594 inside the Outpost with 8595; the hand record drops the crack's portal. entrances_smoke now holds that rule (no Portal at 8594 north, 8594 and 8595 of the Outpost, no model at the crack); CRACK_KNOWN_TICKET removed.
Validation: entrances_smoke in the branch's quick_gate.
Next action: land with the package; no bake needed.
Blockers / unverified: none

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.706/2026-12-07-8594-play-north.png
- <keep>/finds/after-pictures/FIX.706/2026-12-07-8594-side-north.png
- <keep>/finds/after-pictures/FIX.706/2026-12-07-8594-overview.png
- <keep>/finds/after-pictures/FIX.706/2026-12-07-8594-close.png
