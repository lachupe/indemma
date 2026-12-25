---
id: "FEAT.437"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.437 — In-play surfaces keep orientation: room details, cards, examine, large map, transcript, picker, menus
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

Review page 7: the surfaces used while the player stays in the room. Room details lead with the name, a readable
description and the exits, people and services below, Pin easy to find, Copy formats grouped, Drawn/Missing and the
developer data kept within reach (they are wanted). The zone card leads with the zone's name, the painting over the prose
when narrow, the credit with the image. Thing and hover cards: identity, condition and one verb first, hover text short,
anchored to the selection, flipping before they hide a room row. Examine: name, condition and facts, then prose and
equipment, common verbs by the subject. Large map: a restrained frame with location, Find, recenter and a clear exit;
legend and view settings in one corner; Discovery filtering kept, Find too. Find room and prompts: a visible cancel;
exact hits first; places told apart from rooms; whether Go moves the character or the view. Full transcript: a header,
history state and a return to live; the command input anchored. Skill picker: titled for its slot, sections
Skills/Spells, Aliases, Command; Clear slot apart from the commit; the footer always visible. Menus: aligned labels,
shortcuts and checks, grouped, flipping at the screen's edge.

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- Each surface as on page 7, without new play-mode tooltips; the room panel stays visible (the large map excepted).

## Validation

room details, thing card, examine, minimap/large map, console and menu smokes; captures (--menus, --console); quick_gate.

## Decisions and evidence

Review page 7. Drawn/Missing and the Log's automatic lines are wanted words: keep them.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: branch feat/inplay-437-room
Implemented: slice 1, room details (room_details_window.gd): opens on the description, then the exits, then who is here
  and the features and services, the other short fields, the note and saved contents; "Drawn here" folded with its
  counts on the head; the developer part under its own fold (open to begin with); Pin room / Pinned; one Copy menu (as
  text; as JSON with the Developer menu on, greyed without).
Validation: developer_words_smoke (order, fold, Copy menu), room_card_smoke, room_window_interaction_smoke, window_fit_smoke; quick_gate
Next action: slice 4, the large map (storage/ui/feat436-438-plan.md)
Blockers / unverified: no capture taken
Slice 2, thing card (branch feat/inplay-437-cards): name and condition first, MUME's sentence after them; the first verb
  that may be pressed stands alone on the top row as the primary (lead_verb()), the others in rows under it, the marks
  last. Not changed, with the reason: the hover card keeps its full length (the user, 2026-10-01: "Show mobs' stats that
  we know, when pointed at the mob with the mouse"); the cards stand in the world's part of the screen (world_rect()),
  so they cannot cover a room row. Tests: thing_card_smoke, keeper_card_smoke, hover_card_smoke.
Slice 3, examine (branch feat/inplay-437-examine): the name, then the condition and its bar, what is known of the
  creature, then its line in the room and its description, the equipment; the marks in a foot row under everything, the
  other verbs by the subject; the action column goes under the left one where the region is narrower than both
  (stack()). examine_popup_smoke's mark press had looked the button up as "mark.friend" (Godot names it "mark_friend")
  and so never ran: it runs now. Tests: examine_popup_smoke, examine_marks_smoke, lockpick_examine_smoke.
Slice 5, find room and prompts (branch feat/inplay-437-find): a visible × on the prompt field (as Escape); hits ranked
  exact name, then begins with, then holds (MainMenu.search_rank()); each room with its zone, places marked "(place)",
  the map's number only with the Developer menu on; Go renamed Show, and the line says the view goes and the character
  stays (request_room() sends nothing to MUME). Tests: menu_smoke (Cancel, Show, the rank rule).
Slice 9, menus (branch feat/inplay-437-menus): the drop-downs' items hold the label alone and draw the key in the
  menu's own right-aligned key column, as a shortcut switched off (EdgeMenu.show_key(); never acted on by the menu, so
  no key acts twice), the tick in its column as before; menus opened at the pointer (room, group frames, inventory and
  its fill menu) open through WindowPlace.menu_at(): flipped left/up at the window's edges, kept inside. Not moved: the
  rare items -- the registry's tree already keeps Developer entries in their submenu and the Game menu at five; no
  entry was found that a player would miss. Carries slice 5's menu_smoke fix (Exit client), the same commit.
  Tests: menu_smoke (key column, switched off), context_menu_smoke (flip rule, the room menu inside the window).
Slice 8, zone card (branch feat/inplay-437-zone): the Zone's name first (as it was); where the room beside the room
  panel cannot hold the painting at its least height beside the text, the card stacks: the painting with its credit
  under it, over the text, a column wide, the painting at most half the height (stack(), fit_stacked()); side by side
  again where there is room. Tests: zones_smoke (stacked on a narrow screen, fits, back side by side).
Slice 7, skill picker (branch feat/inplay-437-picker): titled for its slot ("Slot 6: a skill, a spell or a command");
  a search line keeps only the pictures and aliases whose name holds the words (search()); the guild sections and Your
  aliases scroll alone, the Command line stands under them, and the foot is always on screen: Clear slot (was "Empty
  this slot", in the head) at the left, apart, Cancel at the right. action_bar_smoke's alias check had expected only
  "f" and failed since the default aliases came: it asks for "f" among them. Tests: action_bar_smoke, hud_round3_smoke.
Slice 6, full transcript (branch feat/inplay-437-transcript): a reading bar over the lines while the reader is open
  (Ctrl+T) or the lines are read back: "Transcript · <tab>", "Live" or "N lines behind" (lines_behind(), counted in line
  heights), and Return to live (return_to_live(): the split closes at the newest line, as Escape). The compact three
  lines keep no header (HUD v1 round 3, the user: the header line is not drawn); the command row stays at the bottom;
  monospace kept. Tests: log_settings_smoke (split_scrollback: the bar, its count, Return to live).
Slice 4, large map (branch feat/inplay-437-map): a frame along the large map's top (minimap.gd build_frame(),
  update_frame()): the room looked at and its zone, Find a room… (the Map menu's entry), Recenter only while dragged
  off the room, Map ▾ (the right-click menu's View and Map sections: camera presets, Go through, Discovery mode) and
  Close (as M). The corner map has none. No legend drawn: the map has none today (a ticket of its own if wanted). Tests:
  minimap_smoke (frame, Recenter, Map ▾, Close), group_minimap_smoke.

## Refresh 2026-12-22

Slices 4 to 9 landed on 2026-12-01: 6165af0997, 2f8b74b328, 57ec04e478, c8cbb6a98e, b7bd1a3b50, 83d8e84ee6. "Next action: slice 4" is over. No slice is left. Open: an independent review and the named checks (tests/minimap_smoke.gd, tests/log_settings_smoke.gd, tests/menu_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
