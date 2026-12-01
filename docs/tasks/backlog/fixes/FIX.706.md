---
id: "FIX.706"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-11-29 (+01:00)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet (filed).
Validation: none.
Next action: find the cause on main's bake.
Blockers / unverified: none
