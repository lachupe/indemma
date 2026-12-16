---
id: "FIX.1129"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "4912b33eea58 2026-12-13"
asked_user: "2026-12-16 4912b33eea58 c34d2df77d1acec8 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1129 — Looting does not work (ground loot / click / dialog)
## Goal and scope

The user, 2026-12-13, from their install `10947ad3` (client `0.2.1`, request `c80006723df9108913ca9c19412384f7`, Halls of Mandos `123251`), verbatim:
"looting does not work"

The request picture shows the player standing in Halls of Mandos (`123251`) with ground items visible (`torch`, `throne of mandos`, and an item below them) and attempting to loot from the ground. Investigate and fix why ground looting fails (check `GroundLoot` / `LootDialog` / `CommandRunner` bindings in `data/config/system/keys.txt` (`Left on item=#select $item`, `Right on item=#examine $item`, `Double Left on item=#take $item`), `GroundItemsView.loot_at()`, `GroundLoot.open()`, `GroundLoot.take()`, `LootRows`, and online `send_get` / `press(&"get")` gating).

Picture: `<keep>/finds/request-pictures/c80006723df9108913ca9c19412384f7.webp`

Fact and owner: not looked up (`tools/facts.py who loot`, `who ground_loot`)

## Acceptance

- Clicking or double-clicking a ground loot icon / heap reliably opens the loot dialog or picks up the item as bound (`#select`, `#take`, `LootDialog` row click and `Grab all`).
- Looting works in live MUME play as well as in automated loot smoke tests.

## Validation

`tools/quick_gate.sh` plus targeted loot smokes (`ground_loot_smoke`, `loot_dialog_smoke`) and live verification.

## Decisions and evidence

- 2026-12-13, UX & UI track (Neon): filed from the user's Cloudflare Worker request `c80006723df9108913ca9c19412384f7` (arrived `2026-12-13T00:12:22Z`, install `10947ad3`, client `0.2.1`).

## Handoff / resume

Updated: 2026-12-13 CET (mume-b0)
Commit: Indemma `fix/1129-ground-looting`, indemma-libs `fix/1129-contents-line-container` @ b5fabced6a (land together)
Implemented: the live test (`<storage>/fix1129-live/`, laptop, Idwar) showed MUME's "On the throne, there are a piece of
cheese, a torch, ..." in the Halls of Mandos. The libs kept that line as one object; the client drew it as ground loot and
sent `get torch`, which MUME refuses; a `get torch throne` that worked was not followed (a get from a container never
changed the room). The user, 2026-12-13: "make throne a container". Now a line of things in or on an object makes that
object a container whose `holds` are the things (libs, spec); the client keeps `holds` as the container's listing (card,
Get verbs, inventory tab) and takes a thing off it on MUME's "You get X from the throne"; a take the action rules stop
says the rule's words in the loot dialog's receipt.
Validation: libs ctest 32/32 (TestRoomContents thingsOnAFixtureTest); room_contents_smoke, loot_dialog_smoke,
selection_target_smoke; quick_gate.
Next action: land both branches together; verify in the Halls of Mandos or any rack room live.
Blockers / unverified: the driver has no double click (step 4 of the live test not run).
