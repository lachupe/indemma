---
id: "FIX.454"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.454 — Developer words only while Developer is on
## Goal and scope

Developer words reach the player: room details shows Stable key, MMapper cell, "live Room.Chars" (`15-room-details.png`); the top status says "Driving"; cards show "Written down in mobs.yml, MumeDB"; Graphics notes say "Ring 0's triangles". These show only while Developer is on; the link status says "Connected".
Files: room_details_window.gd, thing_card.gd / hover_card.gd (provenance lines), link_status.gd, graphics_dialog.gd (notes).

**Out of scope, kept as they are (the user, 2026-11-12, correcting the review):**
- The Log's "(auto: ...)" source lines ("the auto: collector stuff was desired"). Hiding them per source is the player's choice, planned in FEAT.36, not this ticket.
- The room card's Drawn/Missing lines: the user's own design for developer/offline mode; they stay there.
Before hiding anything else as a "developer word", check its ticket history and docs/decisions/current-project-decisions.md, or ask the coordinator: some of it was asked for.
Overlaps FEAT.58 lightly.

## Acceptance

- With Developer off, no file name, id, package name or internal word is shown in room details, cards, link status or Graphics notes (the Log's auto lines and the room card's Drawn/Missing lines stay as they are).
- Room details opens on the description.

## Validation

A rule test with Developer off and on over those widgets; shots of room panel and room details.

Source: Fable UI/UX review 2026-11-12, T7. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

- Room details, Developer off: no source or why under any row; no Stable key or MUME id (the Map id the card shows stays); the Where section moves to the developer part (in Developer it stands in the developer columns); an exit names its room without "(97017)"; the JSON button only in Developer (Pin, Copy, × in both); the Description stands first in both modes; the field tooltips stay, without class names (SkyRule, "the developer's rows"). Copy keeps every row, source and why (FEAT.27).
- Thing card: the credit line stays; with Developer off "mobs.yml" reads "a players' mob list" ("Written down in a players' mob list, MUME wiki, MumeDB"); Developer on unchanged.
- Link status: "Connected" (this window drives), "Connected · rented", "Watching" (another window drives; keeps the user's 2026-10-10 "who is driving"); same words in both modes; "MMapper connected/disconnected/connecting", "MUME disconnected" stay.
- Graphics notes: plain words, technical tails only with Developer on (wording in FIX.458).
- Kept, not hidden (the user's): the Log's "(auto: ...)" lines, the room card's Drawn/Missing lines. Noted, not changed: keeper card and shop status reasons still begin "Observing: another client drives this session" (a reason sentence, not the link status).

Fable's check (2026-11-12, user asleep): no must-fix; accepted that Copy (text) keeps sources and whys with Developer off (FEAT.27), JSON only with Developer on, and the keeper card's "Observing:" reason left for a later package (it now differs from the link status "Watching"). Region reads capitalised with Developer off. Left as notes: exits still say the road class ("· trail"); Graphics option names ("Kit 2k", "Auto (Full on Forward+)").

## Handoff / resume

Updated: 2026-11-12 (filed from the review)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: pick up, set owner
Updated: 2026-11-12, scope narrowed on the user's correction (arch coordinator, 19:33)
Blockers / unverified: none
Updated: 2026-11-12 03:30, ThinkPad UI-4 worker: implemented on fix/ui-package-4 (one squashed commit on main)
Implemented: see Decisions; tests tests/developer_words_smoke.gd, tests/bottom_block_smoke.gd, tests/menu_smoke.gd (no tab of one button), tests/graphics_settings_smoke.gd, tests/hover_card_smoke.gd
Validation: quick_gate + handover_check green on arch; before/after captures in storage-notes/ui-package-4-2026-11-12/ (arch)
Next action: land; morning live check (click a mob next to a keeper: the cells hold still and no name shows through them; room details and Settings Keys/Graphics with Developer off)
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by c9cfe7a55 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
