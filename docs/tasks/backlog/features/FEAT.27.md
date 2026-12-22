---
id: "FEAT.27"
kind: "feature"
status: "done"
priority: "P1"
area: "hud/presentation"
legacy_id: "FEAT.27"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.27 — Compact room information and details, explanatory tooltips, stats and equipment icons

## Goal and scope

User request, 2026-10-13 (Europe/Berlin), after trying FEAT.26 in the game.
Record the UI work for implementation; prepare the button artwork now.
Window interaction defects are tracked separately in [FIX.149](../fixes/FIX.149.md).

### Room information

- Put the map room number next to the room name. Replace the word `Copy` with
  a copy icon, retaining the existing digits-only map-id clipboard action.
  Desired title line: `A Dusty Trail | [light] [terrain] #123 [copy] [details]`.
  Keep light/terrain semantics and room identity intact; long names shorten
  before they cover the icons or room number.
- Revised 2026-12-16 by ADR 0394: the default width is the log column (FIX.1146); 80 characters is the
  width at which rows stop wrapping, and the user drags the card to any width.
- Default room-card width should fit 80 monospace characters of description and
  room content, plus the actual padding and scrollbar. Do not word-wrap this
  room text by default. Respect deliberate resizing/saved size, and provide
  horizontal access or a viewport fallback where 80 characters cannot fit.
  This supersedes FEAT.26's room-text wrap requirement; the user did not ask
  to disable transcript/log wrapping.

### Details layout and explanations

- Make Details about twice its current default width (currently 440 px, so
  approximately 880 px before clamping to the available screen).
- Use two or three compact groups/columns for short fields rather than one
  long label/value column. Description, contents and other prose can span the
  width. Keep scrolling and manual resizing usable on smaller screens.
- Organize MMapper native data first, including the room note when set, then
  overlay data, then developer information. Show the note near description/
  contents, not buried below technical rows. Keep related fields together:
  exits and ways should read as one coherent group per direction.
- Suppress routine `MMapper` source lines and routine mume3d-native labels.
  One section label is enough; a small MMapper icon beside a value is an
  optional alternative. Explicitly annotate overrides/non-default sources;
  keep full provenance, competing values and precedence available through
  explanations/developer inspection and copy/export, without repeating them
  under every normal field.
- Render each effective value once: `Alignment: neutral`, not `neutral /
  MMapper neutral / NEUTRAL`; likewise portalability, riding and other flags.
  Raw enum names belong in developer inspection or explanations when useful.
- Developer information remains conditional on Game > Developer. Place useful
  developer additions next to their related fields when this saves space, in
  a distinct, readable colour: e.g. grid coordinates followed by placement
  offsets. Keep the remaining technical detail in the developer section.
- Add substantial, readable tooltips to field labels/values, description and
  contents. Explain what each means, its units/coordinate space if relevant,
  how mume3d uses it, and which override determines the displayed result.
  For example, explain a frame and which positions/transforms use it; distinguish
  saved room contents from live occupants. Use the actual code/contracts as
  the source of explanations, not guesses. Long help must fit on screen.
  This is an explicit user request for tooltips, overriding the standing
  preference against unsolicited play tooltips in AGENTS.md for this scope.

### Stats and equipment buttons

- Right-align `OB`, `DB`, `PB` at the screen's right side.
- Modes go on the next line, with mood first, alertness second, casting effort
  third: `Aggressive paranoid quick`. Preserve current mode actions and state
  semantics; do not change protocol parsing as part of this presentation task.
- Replace equipment action words `Move`, `Defense`/`Defence`, `Offense`/`Offence`,
  `Casting` with understandable icons: boot/motion, shield, sword, magic spark.
  Existing equipment artwork should still distinguish which item is affected
  (the current placeholders include both cloak and boots). A compact action
  glyph can replace the text beside that item image.
- Prepare artwork now. Wiring icons into the UI and equipment-swap behavior
  are separate: current EquipButtons are presentation placeholders, contain
  five Move/Defence/Offence entries, and have no Casting entry or commands.
  Do not imply that preparing a casting icon implements a casting gear set.

## Acceptance

- Details field rows keep their labels readable (user, 2026-10-14, screenshot of The Grocery,
  kept at `/home/db/mume/storage/room-ui-followup-2026-10-14/details-labels-one-letter.webp`):
  in the three columns every label ("Name", "Area", "Region", "Terrain", "Sky", "Light", "Who and
  what", "Services", "overlay regions" rows) wraps one letter per line and its value floats
  half-way down beside it. A label stays on one line (no wrap; ellipsis only if the column
  truly cannot hold it), the value starts on the label's line (top-aligned) and wraps under
  itself; where a column is too narrow for label and value side by side, the value goes on
  the line under its label instead of squeezing the label. Likely cause:
  `src/runtime/hud/room_details_window.gd` field row (`named.autowrap_mode = AUTOWRAP_WORD_SMART` with
  no minimum width in an HBox beside an EXPAND_FILL value; `vertical_alignment` CENTER).
  Check it at the default 880 px, at the narrowest allowed width and with long values.
- Room title shows name, light, terrain, map id, copy icon and Details icon in
  the requested order; the copy icon copies the same map id as before.
- A fresh room card fits an 80-character prose/content line without word wrap
  on a sufficiently wide screen. Saved user dimensions are retained.
- Details is roughly twice as wide by default, makes productive use of two/
  three columns, includes a set MMapper note, and groups exits with ways.
- Default/native sources and duplicate enum spellings do not inflate rows.
  Overrides remain identifiable and provenance remains inspectable/exportable.
- Developer-only additions disappear when Developer is off; when on, inline
  additions use a consistent distinct colour and remain legible.
- Tooltips explain field meaning and use, including frame, description and
  contents; they stay readable within the viewport.
- OB/DB/PB are at the right edge; the following modes row reads mood,
  alertness, casting effort. Equipment action labels use the prepared icons.
- The four role icons and Copy exist as original, transparent SVG assets with
  documented provenance and a rendered preview.

## Validation

For eventual UI implementation: extend relevant room_card_smoke, hud_smoke,
hud_resize_smoke and room_dossier_smoke contracts, then run a focused quick gate.
Check tooltip content against implementation. Visual acceptance in-game should
include long room names, Developer on/off, native/overridden fields, a set note,
80-character lines, small viewport, and the final stats/button arrangement.

For this intake/artwork change: task_index.py check, SVG XML/rasterization checks,
inspect the preview at intended icon sizes, git diff --check and quick_gate.sh.
No runtime HUD behavior has been changed or visually accepted by this intake.

## Decisions and evidence

- Screenshot: A Dusty Trail; repeated source/enum rows consume height and the
  details body is a long single-column list. User attachment preserved locally
  at `/home/db/mume/storage/room-ui-followup-2026-10-13/reference.png`.
- [FEAT.26](FEAT.26.md) records the previous design. This follow-up supersedes
  its room wrapping, narrow Details layout and per-row source presentation;
  FIX.149 supersedes always-visible corner notches and handles foreground/Escape.
- Relevant implementation: `src/runtime/hud/info_bar.gd`, `room_details_window.gd`,
  `hud.gd`, `stats_bar.gd`, `equip_buttons.gd`, `src/runtime/features/room_dossier.gd`.
  The note is already collected by RoomDossier; improve its visibility rather
  than inventing a new note source. Current Details defaults to 440 px.
- Original vector artwork follows the existing room_details.svg parchment
  colour and small-glyph style. See [icon provenance/use](../../../../assets/ui/icons/README.md).

### User additions, 2026-10-15 (screenshot: Kizdin Crafts, #1)

- The number, the copy icon and the Details icon stand on the left, right after the room name and its light/terrain
  symbols: `Kizdin Crafts [light] [terrain] #1 [copy] [details]`. Today they are pushed to the line's right end
  (`src/runtime/hud/info_bar.gd` title line), leaving a wide gap. This is the order already agreed on 2026-10-14; the
  icons follow the name, they do not right-align.
- The doors line under the exits (`n: door`, `InfoBar.door_line()`, src/runtime/hud/info_bar.gd:958) lists only secret
  doors (the map's `HIDDEN` door flag); an ordinary door is already readable as `[north]`/`(north)` on the exits
  line. This narrows HUD v1 round 4's "every door by name". In the user's example the north door of 1 Kizdin Crafts
  is `HIDDEN` in adra.xml, so it stays listed there. Discovery mode's rules for secrets are unchanged.
  Acceptance: a room with an ordinary named door shows no doors line; a room with a secret door lists it.

## Handoff / resume

Updated: 2026-10-15 (Europe/Berlin).
Branch/worktree: `claude/hud-stats-room-card`, `/home/db/mume/mume3d-hud-stats` (cut from origin/main 82ed0e2cd).
Implemented (this round, the 2026-10-14/15 leftovers):
- Details field rows (`src/runtime/hud/room_details_window.gd`, `RoomDetailsWindow.FieldRow`): the label stays on one line at
  its whole text width (no autowrap; ellipsis only as a last resort), the value starts on the label's line, top-aligned,
  and wraps under itself; where the column leaves the value less than 96 px (and less than its own one-line width)
  beside the label, the value goes on the line under the label on the column's full width. An extra (developer
  addition) stands under the value.
- Title line (`src/runtime/hud/info_bar.gd` `_place_name_line()`): `Name [light] [terrain] #123 [copy] [details]` all at the
  left, the number right after the symbols; a long name is cut before them, the number and both icons stay whole.
- Doors line (`InfoBar.door_line()`): secret doors only (exit flag word `hidden`, the map's HIDDEN door flag); an
  ordinary door reads only as [north]/(north) on the exits line. Discovery's rules unchanged.
Validation: room_card_smoke 145 (new: `details_label_checks()` at the default and at the narrowest width — every label
on one line and never narrower than its text, each value on its label's line or under it; the title-line order and a
long name; FIX.196's description check unchanged and green), room_dossier_smoke 28, hud_resize_smoke 22,
room_window_interaction_smoke 36, doors_smoke 279, door_state_smoke 85, found_doors_smoke 15, hud_round3_smoke 36,
hud_edges_smoke 62; hud_smoke green in the quick gate (its map). Run by hand with MMapper's build arda.xml, hud_smoke has 3 failures
(room 1's symbols and secret north door) and discovery_smoke 1 ("spaces entered openly and by a secret door"), the
same on origin/main 82ed0e2cd: map version, not this branch; hud_smoke's Ctrl+T check failed there too once (flaky).
Gate: `tools/quick_gate.sh` with the 14 touched smokes: 17 of 18, door_state_smoke's map part still expecting an
ordinary door's name; fixed, then `tools/quick_gate.sh door_state_smoke` PASSED (9 of 9, hud_smoke included).
Tests updated for the doors rule: hud_smoke, doors_smoke, door_state_smoke, room_card_smoke (ordinary doors no
longer named).
Unverified: on screen (Details at 880 px and narrow with long values, the title line with long names, the doors line
in Kizdin Crafts #1 with its HIDDEN north door).
Next action: the user checks the visuals in the game; then done.
Proposed changelog: Room card: the number, copy and Details icons follow the room's name and its symbols; the doors
line names secret doors only; Details keeps each label on one line with its value beside it (or under it where the
column is narrow).

Earlier handoff, updated: 2026-10-14 (Europe/Berlin).
Branch/worktree: `opencode/feat-27-room-ui`, `/home/db/mume/mume3d-feat27`.
Implemented (runtime, this round):
- Title line (`src/runtime/hud/info_bar.gd`): `Name [light] [terrain] #123 [copy] [details]` -- the
  number and the copy icon (`copy.svg`) moved from the row under the exits onto the name's
  line; the Details icon stays at the line's right end, the name and symbols giving way
  before the whole group. Copy keeps the digits-only clipboard action and its word as the
  button's tooltip. The user confirmed the order on 2026-10-14 after a first exchange whose
  wording ("move details icon to the left") contradicted its own mockup; the mockup stood:
  `#123 [copy] [D]`.
- Room width (revised by ADR 0394: the default is capped at the log column): the card's default width is 80 monospace characters of prose plus the card's
  margins, the lists' edge padding and their scroll mark, measured with the actual font
  (`InfoBar.prose_card_width()`, `Hud.room_card_width()`). Nothing wraps at that width: a
  long list row is cut with an ellipsis and the description's words are cut at the line
  they have (the whole words stay the name's tooltip and the Details window's). Where the
  card is narrower (a small screen, or dragged by hand) the lists and the description wrap
  again (`_update_prose_wrap()`); a dragged width is still saved as a share.
- Details window (`src/runtime/hud/room_details_window.gd`, `src/runtime/features/room_dossier.gd`): default
  width 440 -> 880 px (LEAST 360); short fields in three balanced columns; the exits with
  their ways grouped per direction (the Ways section's rows read under the direction they
  name, in the accent); the note beside the description and the saved contents; MMapper
  native data first, then the overlay's own rows, then the developer part behind its
  divider; routine MMapper/rule values say no source under themselves (`routine`), while a
  hand edit, an overlay layer, the profile or a live value still names itself; the
  developer's "Our cell" reads inline after "MMapper cell" in the accent; every label,
  value and prose carries a tooltip written from the code (`RoomDossier.HELP`). Copy/JSON
  and the text() export keep every row, source and why (`RoomDossier.to_text`).
- Equipment buttons (`src/runtime/hud/equip_buttons.gd`): the action words are role glyphs
  (move/defense/offense SVGs) over each button's right end, beside the item picture; the
  word stays as the tooltip. No Casting entry, no commands.
- Stats bar: OB/DB/PB right-aligned at the bottom of the corner with mood, alertness and
  casting effort on the line above (already so from HUD v1's `split_modes()`); verified,
  unchanged.
- FIX.149 double-check: its smoke (36 checks) and the other named window smokes pass; the
  `queue_redraw())` typo in `src/runtime/hud/dock_grip.gd`'s hide-reset handler is fixed here.
Validation: room_card_smoke 139, hud_smoke 159 (needs `--map=`), hud_resize_smoke 22,
room_dossier_smoke 28, hud_round3_smoke 36, room_window_interaction_smoke 36,
status_line_smoke 85, hud_edges_smoke 62, scripts_compile_smoke 817; all green in this
worktree. The five FEAT.27 `.svg.import` files (untracked on main) are committed here so
the icons import anywhere.
Unverified: every visual acceptance above, in the game (long room names, Developer on/off,
native/overridden fields, a set note, 80-character lines, a small viewport, the final
stats/button arrangement). No screenshot or live run was requested.
Next action: fix the Details field-row layout (labels wrapped one letter a line, 2026-10-14
screenshot; see Acceptance), extend room_dossier_smoke/hud_resize_smoke with a check that
no label is narrower than its text, then the user checks the visuals in-game.
Proposed changelog: the room card's title line carries the number, the copy icon and the
details icon; the card fits 80 characters of prose unwrapped and wraps again where it is
narrower; Details is twice as wide with columns, grouped exits and ways, one effective
value per field and explanatory tooltips; equipment action words are role glyphs.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
