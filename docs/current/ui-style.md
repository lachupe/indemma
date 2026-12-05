---
status: current
checked: 2026-12-03
---
# UI and UX guide

The one guide for the client's interface: how it scales, its type, colours, spacing, separators, buttons and their
highlights, click feedback, tooltips, windows and their sizes, lists and tables, how data is shown, icons, motion, and
who owns each region of the HUD. It comes from the Fable reviews of 2026-11-12 (the HUD), 2026-12-01 (the dialogs)
and 2026-12-03 (this one, on main 1696a6c70; findings in `<storage>/ux-1203/FINDINGS.md`). Rules come first, each
with its number; examples after. Where the code and this page disagree, the code is today and this page is the
target; a change to a rule here needs the user's word. The six open questions of that review were decided by Fable on
2026-12-03 while the user was away (ADR 0224-0227, section 16); the user may overturn any of them.

The user, 2026-12-03: "I want a clean, crisp interface with no bullshit and still great looks." Read as five tests
that every control, window and line of text must pass:

1. **It is data or a control.** No decoration, no restating, no developer's word, no sentence where a figure does.
2. **It is shown, not written.** A quantity is a bar, a figure in a column or a coloured state word; prose only where
   MUME's own words are the data.
3. **It answers.** Everything pressable changes under the pointer and on the press, and says what came of it.
4. **It is where the eye already is.** Details beside what they describe (right of a list, not under it), a result
   beside its button, nothing over what the player needs.
5. **It is the same everywhere.** One row, one button, one frame, one separator, one tooltip; a second look is a bug.

Standing choices that win over this page ([decisions](../decisions/current-project-decisions.md),
[HUD and input](hud-and-input.md)): a muted, Tolkien-like look; readability over atmosphere; every window stands in
the window area right of the player's frame and its HP bars, which it never covers (ADR 0235, superseding 0016 and 0194); the
Log's "(auto: ...)" lines and the room card's Drawn/Missing lines stay; effects are split by ADR 0191; letter keys are
for play (ADR 0117). Three older choices met the user's words of 2026-12-03 and were decided anew (section 16): tooltips in play (ADR 0226
supersedes ADR 0115 in part), the windows' larger type (ADR 0224 supersedes ADR 0195's numbers), and the interface
growing with the window (ADR 0225).

## 1. Scale

1.1 Sizes on this page are **design pixels** at 100 %. The interface is drawn at one UI scale for everything; no
window or control scales by itself.

1.2 *(ADR 0225)* The UI scale has one owner (`UiScale`), a setting in Settings › Interface: Auto, 85, 100, 115,
130, 150 %. The project's stretch (`canvas_items` / `expand` over 1280 x 800) alone would draw the interface at
`min(width / 1280, height / 800)` (130 % at 1040 px, 180 % at 1440 px); Auto grows half as fast past the design size
(`1 + 0.5 * (stretch - 1)`, rounded down to 5 %: 1080 px 115 %, 1440 px 140 %, 2160 px 185 %). No setting goes past the
stretch itself (the interface never has less room than 1280 x 800; a 150 % step in a 1040 px window is held at 130 %);
below the design size the stretch shrinks it as before. `UiScale.apply()` sets the root's `content_scale_factor` and
follows every resize.

1.3 Text sits on whole pixels: positions and sizes are rounded (`roundf`), no label is scaled by a transform, and no
size outside the type scale exists.

## 2. Type

2.1 One face for the interface (the bundled sans, FEAT.238); monospace (`HudStyle.monospace()`) only for the room
flow and the transcript. Two weights: regular, and bold for the room name, a table's sorted column head and a figure
that is the point of its tile. No italics, no underline, no all-capitals except the 10/11 px group heading (2.4).

2.2 **The scale**, design pixels. The HUD's sizes are named in code; a window maps them (`HudStyle.window_type()`).

| Step | In-play HUD | Window (ADR 0224; was 0195's) | Used for |
|---|---|---|---|
| TINY | 10 | 11 (12) | key hints, column heads, notes, group headings |
| SMALL | 11 | 12 (13) | controls, list and table rows, key/value rows |
| BODY | 12 | 13 (14) | reading text (MUME's words, descriptions), fields |
| TITLE | 14 | 14 (16) | a card's title, a section's title, the room name (bold) |
| WINDOW | 16 | 16 (18) | a window's title |
| HERO | 20 | 20 | the start screen's word only (the logo screen has its own face, ADR 0209) |

Window controls keep the 28 px target (`WINDOW_HIT`).

2.3 **A list row is SMALL, never BODY** (the user, 2026-12-03: "Char seletion screen uses too big font imho"): the
name in `title` colour at SMALL, the other columns at SMALL in `text`, metadata at TINY in `text_dim`. Emphasis in a
row is colour and weight, never a larger size.

2.4 A group heading inside a window is TINY, capitals, `text_dim`, letter-spaced 1 px, with a rule under it (4.4):
`HudStyle.group_heading(column, words)`.

2.5 Figures in columns are right-aligned with tabular digits; a unit is `text_dim` after a thin space ("12 lb",
"34 %"). An unknown figure is "—", never "0", "?" or empty.

2.6 A line of reading text is at most 76 characters (about 560 px at BODY in a window); a wider body gets columns,
not longer lines.

2.7 Text never truncates silently: a name that does not fit ends in "…" and its full text is its tooltip (7.2 d).

## 3. Colour

3.1 Colours are palette tokens (`HudPalette`), never literals; a palette is a theme file, `data/ui/themes/<name>.json`,
read by `UiTheme` (`ui_theme.gd`; tokens in `data/ui/tokens.json`). A new need is a new token.

| Role | Token | Hex | On window ground |
|---|---|---|---|
| Primary text | `text` | #e9dfc7 | 14.6:1 |
| Secondary text | `text_dim` | #a69d8e | 7.2:1 (grounded text only) |
| Titles | `title` | #f2e8cf | 15.8:1 |
| Selection, picked | `accent` | #b08d56 | 6.2:1 |
| Hover/focus edge, primary button | `focus` | #c9a66b | 8.4:1 |
| On, gained, friend | `good` | #9cad7a | 8.0:1 |
| Waiting, partly | `partial` | #d8b36a | 9.7:1 |
| Warning, hostile | `warning` | #cc6a3c | 5.2:1 |
| Danger, destructive | `danger` | #d1453d | 4.3:1 (11 px bold or larger; never 10 px) |
| Edge | `outline` | #6b5a40 at 0.80 | 2.3:1 (decorative) |
| Window ground (new) | `surface_window` | #0f0d0b at 0.98 (`surface_dense` made opaque) | - |
| Corner ground (new) | `surface_corner` | #080706 at 0.85, a gradient (`HudStyle.corner_ground()`) | - |
| Card ground | `surface_dense` | #0f0d0b at 0.84 | text 11.1 / dim 5.5 over sand |
| HUD ground | `surface` | #171411 at 0.62 | text 6.0 / dim 3.0 over sand |
| Vitals | `hp` `mana` `moves` `xp` | #a8463b #56708c #6c7d4b #b08d56 | fills only, never text |
| Status line's mood and spellcasting | `mood_cool` `mood_normal` `mood_unsaid` | #9eccf2 #9ec785 #b2bdc7 at 0.45 | the status line only |

New tokens this guide needs: `row_hover` (`accent` at 0.12), `row_picked` (`accent` at 0.30, today
`HudStyle.PICKED_ALPHA`), `rule` (`outline` at 0.45), `press_flash` (`focus` at 0.45, today `FLASH_ALPHA`).

3.2 (1) three-step states use `good / partial / danger` everywhere (item condition, freshness, follow state,
modes; the status line's mood words excepted, above). (2) `text_dim` only on a ground of alpha 0.6 or more. (3) No colour literal in `src/runtime/hud/` outside
the theme files; a new need is a new token. (4) Every state keeps a word, icon or shape besides its colour
(already the palette's rule). (5) No cool greys or blues outside mana, water on the map, and the map's guild mark.

3.3 One hue per meaning in a view: `focus` (brass) means "the pointer or the keyboard is here" and the primary action;
`accent` (bronze) means "picked / on"; `good`, `partial`, `warning`, `danger` mean state. Brass is never used for
decoration, a heading or a figure.

3.4 At most one primary (brass-edged) button shows in a window at a time.

**The status line's mood, spellcasting and alertness keep their designed colours** (HUD v1 round 3; the user,
2026-11-12, FIX.453: "The colours need to stand out and be noticeable, even just in the corner of an eye"): on the
bare row normal `mood_normal` green, wimpy/prudent/defensive/thorough `mood_cool` blue, brave/aggressive/berserk and
quick/fast `danger` red, paranoid `danger` (grey `text_dim` while not); a bold mood or a hasty casting sits on a
faint ground of its own colour (0.22) with an edge of it (0.55). Rules 3.2 (1) and (5) do not apply to them; their
font, size and everything else follow this page. OB, DB and PB keep their own hues too (`figure_ob` `figure_db`
`figure_pb`, a rise or fall `figure_rose` / `figure_fell`).

**Read at a glance over daylight** (the user, 2026-11-12: "Yes, make them stand out"): the status line's words,
figures and letters and the hero's name carry a 4 px dark outline (`glance_outline`, `HudStyle.glance()`) and stand
on a corner ground, darker rather than brighter ink (the user, 2026-11-12: "Gradually more dark"):
`HudStyle.corner_ground(control, corner, reach_down, alpha, hold, pad, bleed)`, the token `surface_corner`, darkest in
the screen corner the block stands in, running on to the screen's edges there (`bleed`) and easing out over a tail past
the block (`pad`). The figures' freshness fades no lower than 0.72.

## 4. Spacing and separators

4.1 **Scale: 4 / 8 / 12 / 16 / 24.** Window margin 12; card margin 8; between rows 4 (list rows 2); between a label
and its control 8; between groups 12; between columns 16; between a window's head, body and foot 12. No other gap
exists (today 0-28, most common 6: 6 becomes 4 or 8, 10 becomes 8 or 12, 14 and 20 become 16).

4.2 Corner radius: 4 windows, cards, buttons, fields and rows; 9 pills; 2 bars and meters.

4.3 **Space separates first.** A rule is used only where space alone leaves two things reading as one.

4.4 **One rule** (`HudStyle.rule()`): 1 px, the `rule` token, never brighter, never a 2 px line, never a box round a
group that a heading already names. Horizontal rules stand (a) under a window's head, full width, (b) over a window's
foot, full width, (c) under a group heading, as wide as the group. Vertical rules stand between two panes of one
window (list | details) and between sections of a button row. Margins: 8 above and below a horizontal rule (12 at the
head and foot), 12 either side of a vertical one.

4.5 No rule between list rows (the row grounds do it, 9.3), none between a label and its value, none doubled with an
edge (a framed panel next to a rule), and none in the in-play HUD except the one between figures and modes at the
lower right.

4.6 A frame (1 px `outline` edge) is for things that float: windows, cards, tooltips, menus, action cells. Panes and
groups inside a window have no frame of their own.

## 5. Buttons and their states

The user, 2026-12-03: "I liked buttons highlights for example.", and later the same day: "I actually was talking
about one change previous review introduced - highlighting "default" or "agreeable" choice" (ADR 0227, amended). The
highlight the user meant is the **default mark**: the standing 1 px `focus` edge on a dialog's default or agreeable
choice (Play online, Play Idwar, Rent and log off, Buy, Practise, Continue, Save), shown at rest, before the pointer
comes. Every window and dialog with such a choice marks it, and only through `HudStyle.set_role(button, &"primary")`
(or `HudStyle.window_button(..., &"primary")`): the `WindowPrimary` theme variation draws it; no window copies the
look. A disabled default keeps a faint edge (the edge at half strength), so the default still reads while it waits
for its input. `tests/window_frame_smoke.gd` counts the windows whose default is not marked; the ceiling
("defaults" in `tests/hud_style_ratchet.json`) only falls. The hover (5.1) stays as Fable decided: every pressable
thing has the same five states, drawn the same way, with no exception by window.

5.1 **States** (all kinds; the kind only sets the resting look):

| State | Ground | Edge | Words | When |
|---|---|---|---|---|
| Rest | `button` | none (framed kinds: `outline`) | `text` | |
| Hover | `button_hover` | 1 px `focus` | `focus` | within one frame of the pointer entering; no fade-in |
| Pressed | `button_pressed` | 1 px `focus` | `title` | while the mouse button is down |
| On (toggle, tab, picked) | `button_pressed` | 1 px `accent` | `title` | persistent; hover on top swaps the edge to `focus` |
| Keyboard focus | as rest | 1 px `focus` | `text` | only where the dialog holds the keyboard (outside play) |
| Disabled | `button` at 0.5 | none | `text_dim` at 0.7 | says why in its tooltip or in the line beside it (7.2 c) |

5.2 **Kinds.** Window button (`HudStyle.window_button()`, 28 px high, 8 px side padding, least width 72);
primary (`WindowPrimary`: a 1 px `focus` edge at rest too); destructive (`WindowDanger`: `danger` words; its hover
edge is `danger`); HUD pill (`soft_button()`, radius 9, 24 px hit); framed HUD button (`framed_button()`, `outline`
edge at rest: system buttons, action cells); bare word (`bare_button()`: only its words at rest, the whole hover look
under the pointer: mode words, figures); icon button (a 16 px glyph in a 24 px (HUD) or 28 px (window) square, its
name its tooltip).

5.3 The hover look is drawn by the theme (`HudPalette._write_base_controls()` and the `HudButton` variation), not by
a window: no `add_theme_stylebox_override("hover", ...)` outside `hud_style.gd` (ratchet to 0).

5.4 **Order in a foot:** [destructive, apart, left] ... [Cancel/Close] [secondary] [Primary]. "Destructive" is
irreversible loss only (Quit, Delete, Reset keys). Enter = primary where the dialog holds the keyboard; in play the
command line keeps Enter and a window takes the mouse and Escape only. Escape = dismiss.

5.5 A primary is named for its outcome beside what it acts on ("Buy 3 · 4s 20c", "Play Idwar", "Rent and log off");
never "OK", "Apply", "Submit". A button that opens a further step ends in "…".

5.6 A button never changes width while it shows: its least width is the widest of its words
(`HudStyle.status_width()`).

5.7 **Targets:** 24 x 24 least in play, 28 high in windows; list rows 24 in windows (20 in the HUD); action cells 42.
The hit area may be larger than what is drawn (`HudStyle.close_button()`, `hit_floor()`, `pad_to_hit()`). Two targets
are at least 4 apart.

## 6. Click feedback

6.1 **Under 100 ms something moves.** A press shows the pressed state at once (5.1). An action that sends to MUME
then shows *pending* on the control itself: its words dim to `text_dim` and a 2 px `partial` line runs along its
bottom edge until MUME answers or `PENDING_SECONDS` pass; the control is not pressable meanwhile. A click never flips
a state by itself: the state changes when MUME says so.

6.2 **The outcome is said beside the action** by `ActionReceipt`, one line, left of the button it reports on:
done `good`, a quote `accent`, partial `partial`, refused MUME's own words in `warning`. It stays 4 s, or until the
next action. Nothing is reported only in the Log.

6.3 **A local action** (sort, filter, tab, tick, copy) takes effect in the same frame and needs no receipt; Copy
flashes its button's words to "Copied" for 1.2 s.

6.4 **A row** shows `row_hover` under the pointer and `row_picked` when chosen (9.3); a double click is always "do the
primary on this row" and the foot's primary names it.

6.5 **A drag** lifts the item (its picture follows the pointer at 0.85 alpha), every place that would take it lights
with a 1 px `focus` edge, the one under the pointer fills with `row_picked`, and a place that would refuse shows no
change; on the drop the source dims until MUME answers. A drop that MUME refuses puts the item back and says why (6.2).

6.6 **A flash** (`press_flash`, 0.35 s, once) marks a thing that changed without the player touching it: a figure
that moved, a row that arrived. Never a loop, never a blink.

6.7 A blocked press is never silent: the control's tooltip or `ActionNotice` says why ("In a fight", "MUME has not
answered yet").

## 7. Tooltips

*(ADR 0226, superseding ADR 0115's "No need for extra tooltips in non-editor mode" in part: the code carried about 50
`tooltip_text` lines in play, and the user, 2026-12-03, lists "Tooltips" among the wanted improvements. Tooltips are
allowed in play, but only to name things. Amended by the user the same day: "Actually i'd like to keep things like item
stats, spells info, additional effect info and may be some more. For the normal UI - i am fine. Possibly we need to
remove the tooltip that shows info where the props came from. Keep that for the room info details": game information
explains, see 7.5.)*

7.1 One tooltip look (the theme's `TooltipPanel`): `surface_window` ground, 1 px `outline`, radius 4, padding 8 x 4,
SMALL `text`, at most 2 lines of 40 characters (a game-information hover, 7.5, as long as its facts need). It appears after 0.5 s at rest, 8 px below the pointer, flipped to stay
on screen, and goes at once on a move or a press. No tooltip in the first-person view while the pointer steers.

7.2 **A plain UI control's tooltip names; it does not explain.** Allowed, and only these:
   a. an icon-only control: its name and its key ("Inventory · I");
   b. an effect, mode or state icon: its name and what is known of its length ("Shield · about 12 min left");
   c. a disabled control: why, in one line ("No shop in this room");
   d. a truncated text: the full text;
   e. a figure or abbreviation: its long name and its age where it has one ("Offensive bonus · from stat, 2 min ago");
   f. the game-information hovers (7.5) and the hover cards the user asked for (a mob's known stats, an item's stats,
      a zone's name).

7.3 Not allowed: a tooltip on a control whose words already say it; a sentence of help (help is a line under the
row, or the newcomer guide); a tooltip as the only place a fact, a consequence or a price is said; where a value came
from or how sure it is (a prop's provenance, its rule, hand line or words, lives only in the room's details; the
prop hover names the prop and no more).

7.4 Every icon-only control has a tooltip (7.2 a) and every disabled control a reason (7.2 c):
`tests/tooltips_smoke.gd` holds both and forbids 7.3's first case; `tests/test_hud_style_contract.py` forbids a
tooltip literal of two sentences or over 80 characters, and tooltips_smoke a shown one, both but a game-information hover
(7.5).

7.5 **Game-information hovers explain freely** (ADR 0226 as amended): a hover about a game thing, an item's stats (the
item card), a spell's or skill's info (the skills window's card), an effect's info (its name, what it does, how long is
left: the effects row, the troubles' column, the notices), a mob, a figure. It is set through `HudStyle.game_info()`,
the one marker the checks read (`HudStyle.GAME_INFO`); a plain control never uses it.

## 8. Windows

8.1 **One frame** (`HudStyle.window_ground()`, `window_head()`, `window_foot()`): `surface_window` ground, 1 px
`outline`, radius 4, margin 12. Head: title (WINDOW, `title`) left, head actions, "×" right in a 28 x 28 hit; a rule under it. Body. A rule, then the foot: the receipt left, buttons right
(5.4). No "Close" button elsewhere. Tabs are a TabBar in the head row or directly under it, never a second window
title. Step screens whose dismiss is navigation keep that word in the foot and have no "×".

8.2 **Three size classes**, declared by the window, fitted by one place (`WindowPlace.fit(panel, &"compact" |
&"list" | &"workspace")`, the classes in `WindowPlace.CLASSES`); no window sets `custom_minimum_size.x` from a constant
of its own. A window that folds a pane where narrow (8.5) passes `may_fold`: it may then narrow to the compact class's
least.

| Class | Width (least - preferred - most) | Height | Windows |
|---|---|---|---|
| Compact | 320 - 400 - 480 | content, at most 0.7 of the screen | login, start, log off, inn, loot, prompts, confirmations |
| List | 480 - 640 - 760 | content, at most 0.8 | trophies, skills, guild, offline profiles, graphics |
| Workspace | 720 - 920 - 1080 | 0.8 of the region | character select, inventory and sheet, shop, settings, keys, room details |
| Stage | 920 - 1400 (its stage decides) | the whole room | the profile editor's create and edit pages |

A **stage** window (FIX.918; the user, 2026-12-05: "There is space left and right of the figure. Figure selector up or
below fogure the rest in sections left and right"; the Fable review of that day) stands around one figure:
`WindowStage` lays out three zones by meaning, the figure in the middle with its own controls under it (the selector,
the poses, as wide as the figure), and two equal sides for the sections, as wide as their content needs, at most 420; the profile editor has Character
and Portrait left, Discovery and Start right, the foot across the whole width.

The figure scales with the room the HUD gives (`WindowPlace.fit_to()` tells the stage, up to the class's 1400 wide),
keeping 8:11, between 275 and 660 tall; where the sides at their least leave too little, the figure gives way (down to
200 wide), and under that the right zone goes under the left. Lists of sections use `WindowColumns` (columns before a
scroll, `WindowColumns.spread()`); a stage holds none.

The Settings window shows its seven categories as tabs along the top at every width (ADR 0263; it replaces FEAT.432's
rail), the page under them the window's full width for its columns of groups.

8.3 **Content-sized within the class:** a window is as wide as its content's preferred width and as tall as its
content, between the class's least and most; then clamped to its region. A body taller than its room scrolls
(`HudStyle.scroll_body()`), head and foot staying; a window never scrolls sideways. A list shows at least 6 rows and
at most what fits; it does not reserve height for rows it does not have.

8.4 **A window never covers what the player needs:** in play, the player's frame with its HP bars, the action bar,
the lower right, the minimap and the loading line; before a character is in, another window's rows or its primary
button. Windows stand in the one window area (ADR 0235, the user 2026-12-03: "Let inventory dialog take more space.
Allow all dialogs to take space up to avatars HP bars."): `Hud.window_area()`, through `Hud.dialog_region()`; it may
cover the room info panel. The sheet (the inventory) fills the larger side of it (`Hud.largest_area()`).

8.5 **Details stand to the right** of the list they describe wherever the window is at least 720 wide (the user,
2026-12-03: "Info for character appears BELOW, while there is plenty of space to the right"): list pane, a vertical
rule, a details pane 280-360 wide with its own actions at its foot. Narrower, the details fold under the list.

8.6 **One window at a time per place:** opening a second window in a region replaces the first (the sheet's pages are
tabs of one window); a confirmation is a step inside its window (body swapped, foot swapped), never a second window
over it.

8.7 **The loading panel's place** (the user, 2026-12-03: "The window is covered by shader loading status. Shader
loading may be wider, take less vertical space"): one line at the very bottom edge of the screen, full width less 12
either side, 28 high: `[title · percent] [bar, expanding] [what is compiling, dim] [seconds] [Details]`. It is not a
window and never stands over one. In play ("Settling · you can move") it is the same one line, at most 560 wide, over
the action block (never over the bar or the lower right), gone 4 s after it is ready (ADR 0227); which form shows is
`LoadingPanel.in_play()`, decided again at every placing. In both forms it reports its band, from its top to the
bottom edge (`WindowPlace.set_bottom_band()`), and every window region stops above it (`Hud.window_floor()`): no
window lies under the line, before play or in play (the verdict of 2026-12-03). Window regions also keep clear of the
minimap (`Hud.clear_of_map()`: left of it where the window fits, else from under its foot). Details opens the step list upward as its own
Compact window in the middle, on request only. Why a step is slow is one dim line inside Details, not on the bar.
With ADR 0209's logo screen the same bar is the logo screen's bar; there is one bar, not two.

8.8 **Empty and waiting:** an empty list is one `text_dim` line in the list's place with its frame hidden
(`ActionReceipt.show_empty()`), naming the way out ("No trophies listed yet · Refresh"); a list being asked for shows
"Asking MUME…" there, never an empty frame.

8.9 **Who decides a window's layout** (FIX.918, FIX.920; the code carries no comments, this is its map):

- `WindowPlace` takes every window `Hud.add_popup()` gives it (`take()`), and on each show, size change and HUD layout
  places it (`place()`): `fit_to()` tells the window its room (`fit_room()` where it has one), applies its size class
  (`apply_class()`), lays a stage out (`stage()`), spreads its columns (`spread()`), and only then shortens its
  scrolling bodies (`fit_bodies()`) where nothing more fits; `window_rect()` stands it in its region; `fill()` does the
  same for the sheet; `popup()` and `menu_at()` place Godot Windows and menus.
- `WindowColumns` holds a window's sections (groups of rows) in order; `WindowColumns.spread()` is the one rule for how
  many columns: one more while the window is taller than its room, the window with one more still fits the room's width
  and is lower for it. Each column is as wide as its widest section, at least `column_least` (`many_least` where two or
  more stand side by side); extra width is shared alike. The Settings window's pages use it, all pages one count.
- `WindowStage` lays out a window around one figure (8.2's stage); `WindowStage.sizes()` holds its arithmetic; the
  sides' least is the widest part their content needs (the portraits wrap, so one card), at most 420.
- `DialogStack.raise()` is the one owner of which window is in front: the newest for Close dialog and drawn last on the
  window layer (the HUD's popup layer, group `window_layer`). Every show of a window, a dialog, the sheet and the prompt
  field comes through it.
- Rule tests: `tests/window_room_rule.gd` (in `window_fit_smoke`: columns before scrolling, nothing cut off, the stage),
  `tests/window_front_rule.gd` (in `window_region_smoke`: the window opened last in front). The Graphics dialog stays one
  column by the user's word (2026-12-05: "graphics shouldstay as it was - one column"), named in the room rule.

## 9. Lists and tables

9.1 **One row component** (`ListRow.new(cells, columns)`, `set_picked()`, `set_state()`; signals `picked` and
`activated`), one table head (`HudStyle.list_head(columns)`, signal `sort`), used by every window (character select, offline
profiles, trophies, skills, guild, shop, loot, keys). A `Tree` or `ItemList` styled by the theme may stay where it
already matches 9.2-9.4.

9.2 **Columns.** The name column expands; every other column is as wide as its widest value plus 16, right-aligned
for figures, left for words. The head is TINY `text_dim`, aligned as its column, with a rule under it; a sortable head
is pressable (hover 5.1), the sorted one bold with "▾" or "▴". At most 6 columns; a 7th fact goes to the details
pane.

9.3 **Rows:** 24 high (28 where a row carries a picture), 8 px side padding, grounds alternate `CLEAR` and `fade(0.04)`;
`row_hover` under the pointer; picked = `row_picked` ground with a 2 px `accent` bar at its left edge (no bright
border round the row). One row is preselected where there is an obvious one; Up/Down move it and Enter is the primary
where the window holds the keyboard.

9.4 **State in a row** is a word in its own column coloured by 3.2 (1) with a shape before it where the row is
scanned ("● in the game", "ready", "wait 4 min", "retired"; the character list's columns are ADR 0227's). The common state (ready) is `text_dim`; only the
exceptions take colour.

9.5 **Show what the source shows.** A list made from MUME's own list keeps every column of it that a player
decides by (the user, 2026-12-03: "dropped important information from the original list - last login, retired or
not"); a column is dropped only when it is in the details pane and never needed to choose between rows.

9.6 Tools stand over the list in one row: search (expanding, with a "×" to clear) left, then filters, then actions
that are not about one row (Refresh, Create…) right. Sorting is by the column heads, not by a row of buttons. The
count ("14 characters", "212 trophies, 9 shown") is TINY `text_dim` under the list, left.

9.7 A long list scrolls inside the window with the head staying; the scroll bar is 6 wide, `outline` on `CLEAR`,
`focus` under the pointer.

## 10. Showing data

10.1 **Key and value** (`HudStyle.fact_rows()`): a two-column grid, keys TINY/SMALL `text_dim` left, values SMALL
`text` in one aligned column 12 to the right of the longest key; rows 20 apart. Never "Key value" run together in one
label, never a "·"-joined line of four facts where a grid fits.

10.2 **A pool or a progress is a meter**: a 6 px bar (radius 2, `bar_back` ground, the pool's fill token) with its
figures right-aligned over or beside it ("94 / 120") and its state word after ("Hurt"). Used for hit points, mana,
moves, experience and travel points to the next level, a skill's knowledge, a trophy's knowledge, the burden, the
start-up bar. One component in windows (`Meter.new(fill_token)`, `set_value(now, most, word)`, `set_percent(percent)`); the frame's
`VitalBar` draws the same bar.

10.3 **A headline figure is a tile**: the figure at TITLE bold over its name at TINY `text_dim`, 64 wide, in a row
(OB, DB, PB, Armour; the seven abilities). A figure that moved since the last reading flashes (6.6) and shows the
change dim beside it for 4 s ("+3").

10.4 **Money** is always `MoneyView` (coin marks and figures), right-aligned in tables.

10.5 **Freshness** shows only when not fresh: a `partial` or `danger` dot before the group's heading and one line
naming what is out of date beside Refresh. A fresh sheet shows no dots and no "All figures current".

10.6 **A list of words from MUME** (effects, affects, welcome in) is a row of chips only where each can be acted on;
otherwise comma-joined text. "none" is `text_dim`.

10.7 A window leads with what identifies its subject (name, level, class; the shop's keeper; the room), then the
figures decided by, then the rest; reference facts (age, height, weight) come last and may fold.

## 11. Icons

11.1 One library (`HudIcons`, `assets/ui/generated/v1`, `assets/ui/icons`): 16 px glyphs for controls (single colour,
drawn in `text`, `focus` under the pointer), 24/32/42 px pictures for items, effects and action cells. No emoji, no
Unicode pictograph as an icon except "×", "▾", "▴", "…", "●".

11.2 An icon stands for a thing or a state (an item, an effect, a wear place, a coin); a verb is a word. An icon
alone is allowed only where its meaning is learned once and seen all day (the system strip, the minimap's tools, the
effects) and always has a tooltip (7.2 a).

11.3 State is told by shape as well as colour: on = whole with a bar under it; waiting = dimmed with a dotted bar;
faded = struck through; trouble = ringed (`CharacterEffects`, `EffectsStrip`). The same shapes everywhere.

11.4 A missing picture is a lettered mark on the same ground and size, never an empty cell or Godot's default icon.

## 12. Motion

12.1 Motion says a change; it is never ambience. Durations: state change 0 (same frame); a thing entering or leaving
a list 0.18 s slide (`SLIDE_SECONDS`); a flash 0.35 s; a notice fades over 0.5 s after its stay; a window opens and
closes at once (no fade, no scale). Ease out, never a bounce or an overshoot.

12.2 Nothing loops except a progress in flight (the pending line, the start-up bar) and the hit points' critical mark.

12.3 Layout does not move under the pointer: a row or button that appears does not shift a target the pointer is over
within 0.3 s of a press; cells reserve their widest value (5.6).

12.4 A stay is long enough to read: 2 s plus 1 s per 12 characters, at most 10 s; a critical notice 10 s.

## 13. HUD regions and who owns them

13.1 `Hud.layout()` gives each region its rectangle and nothing else; **each region lays out its own inside** and
reports its least size. Hud does not position a region's children.

| Region | Owner | Holds |
|---|---|---|
| Top left | `UnitFrame` | portrait, bars, experience, and the good effects' row (`CharacterEffects`) as its own child |
| Under it | `InfoBar` | the room card |
| Top right | `Hud` (clock strip), `Minimap` | clock, menu glyphs, minimap, quick strip |
| Bottom left | `ConsolePanel` | log, command row, mode letters |
| Bottom middle | `ActionBar` | orders, selected line, cells |
| Bottom right | `StatusCorner` *(new)* | bottom up: system buttons; a rule; modes; figures; the troubles' column; change notices |

13.2 **The lower right is one container** (`StatusCorner`): right-aligned, bottom-anchored, 8 from the screen's edges,
rows 24 high with 4 between, one rule (4.5) between figures and modes; it reports its top and left so the action
block and the side panels keep clear. Its rows keep their order and right edge whatever shows; a row that is hidden
leaves no gap. The troubles' column grows upward from the figures to 12 under the minimap, then folds into "+N".

13.3 **The avatar's bar is one component**: the good effects' row is a child of `UnitFrame`, sized by it; the frame
is laid out once per layout and reports its height.

**Corner grounds** (FEAT.266; the user, 2026-11-12: "Gradually more dark and place most important things closer to the
corners"). One layer, `HudCorners`, draws them under every corner block:

| Block | Corner | Alpha | Note |
|---|---|---|---|
| Player frame and room card | top left | 0.78 (`HudFade.ROOM_ALPHA`) | one ground for both, drawn by the ground layer, not the card (FIX.489: two stacked read as a double; no two grounds overlap); the far "N.orc" words `text` + glance outline |
| Log lines | bottom left | 0.55 (`LOG_ALPHA`, the Log background setting) | only behind the written lines + 8; the lines stand on the command row |
| Command row, C·R·S·W | bottom left | 0.85 | rises to the log's strength at its top |
| Lower right (effects, OB/DB/PB, mood, aliases, system) | bottom right | 0.85 | 80 px past its leftmost word; today's order |
| Clock strip | top right | 0.85 | the clock in the very corner, the menu's glyphs left of it |
| Group members | - | flat 0.75 (`GROUP_ALPHA`) | `surface_corner`, so their dim state words read 4.5:1 |
| Fight line / Target-Door line pills | - | 0.62 / 0.75 | `surface_corner` |

Rules (`tests/hud_corners_smoke.gd`): each ground deepens toward its corner; no ground edge shows inside the screen
(grounds that meet differ by at most 0.08); each holds at least 0.7 of its strength at its block's farthest words and eases
out over its tail (decided by Fable, 2026-11-12); the scene's centre (the ellipse at 50% / 47%, semi-axes 26% of the width
and 28% of the height) has at most 0.08 of ground in all (`HudFade.CENTRE_MOST`), and words there rely on their glance
outline; over daylight sand (#c2b28c) `text` reads 7:1 at a 0.78-or-stronger ground's anchor and 4.5:1 at its farthest
words, the log 4.5:1; `text_dim` only where it reaches 4.5:1 (on 0.75 or more). Effects stay coloured words (no chips; the
user, 2026-11-12), and all four C·R·S·W letters stay shown.

13.4 Effects stay as ADR 0191 has them; a good effect and a trouble use the same icon size (20), ring and state
shapes (11.3) in both places.

## 14. Words

14.1 Player's words, never the program's: no file name, slug, class name, "MMapper's connection", "build it",
".deleted". MUME's own words are quoted as MUME's ("MUME says: ...").

14.2 Sentence case; no full stop on a label, a button or a one-line notice; "…" for "opens a step" and "in
progress"; "·" joins two facts of one line, at most three.

14.3 A consequence stands in the body next to the button that causes it, in plain words, before the press.

14.4 One name per thing across windows (the sheet's tab, the menu entry, the system button and the key hint agree).

**Action states and the receipt** (FEAT.433, the dialogs review pages 4, 5, 8): one helper, `ActionReceipt`, a short
line beside the action it reports on (left of Grab all in the loot foot, in give mode's strip, beside Buy and Sell
ticked, in the inn's action foot). Pending is dim and disables the buttons it guards until an answer comes (or it is
given up after `PENDING_SECONDS`, nothing resent); done is `good`; a quote (the inn's offer, a keeper's value) is
`accent` and never "done"; partial is `partial` and the window marks the rows it names ("left"); refused carries MUME's
words in `warning`. An empty list is one short line with its frame hidden (`ActionReceipt.show_empty()`). A selection
stays as it was while its action is pending. tests/action_receipt_smoke.gd holds the rules.

**Laid out by task** (FEAT.434, the dialogs review page 4; FIX.820): the inventory's doll always stands beside the
carried list, in every size, tab and state (the user, 2026-12-03: "I wanted character silhoute to always be there");
dragging onto the doll wears, off it removes. A narrow sheet shrinks both columns to their least widths
(`InventoryWindow.DOLL_LEAST`, `CARRIED_LEAST`; the list's tool rows wrap); narrower still the sheet runs on over the
minimap, never over the player's frame (ADR 0235). FEAT.434's Equipment / Carried switch is gone. The Ground is a labelled drawer ("Ground (4) ▾"). An action names its source, destination and amount before
it goes: the chooser's title names the item, its line "item → destination", its button Wear here, Move here, Pour here
or Give N; Get all names its count and container ("Get all 5 from Pouch"), Grab all its count; Cancel remaining names
the steps left, in `warning`, apart from the sheet's "×". The character sheet leads with name, level, class and vitals,
then "Combat and survival", then "Character"; only a part out of date shows its freshness dot, and a line under the lead
names those parts. tests/inventory_layout_smoke.gd holds it.

## 15. Tests that hold it

`tests/window_frame_smoke.gd` (8.1), `tests/window_fit_smoke.gd` and `tests/window_region_smoke.gd` (8.2-8.4, 8.7:
no window's rows or primary under the loading band), `tests/startup_in_game_smoke.gd` (8.7 in play: no window under
the line or on the minimap, the line over no part of the action block), `tests/hud_targets_smoke.gd` (5.7), `tests/hud_corners_smoke.gd`
(13), `tests/action_receipt_smoke.gd` (6.2), `tests/inventory_layout_smoke.gd` (the doll always shown),
`tests/tooltips_smoke.gd` *(new, 7.4)*, `tests/list_row_smoke.gd` *(new, 9.1-9.3: every list window's rows come from
the one component, one row preselected)*, `tests/test_hud_style_contract.py` *(new, ratchets to 0: colour literals,
hover overrides outside hud_style.gd, font sizes outside the scale, separations outside 4.1, `custom_minimum_size.x`
from a window's own constant)*.

## 16. Decisions behind this page

The review's six questions (`<storage>/ux-1203/FINDINGS.md`, "Questions for the user") were decided by Fable on
2026-12-03 while the user was away (the user: "fable is decider for complicated things"); the user may overturn any of
them, and each stands in FEAT.475's "Question for the user" until the user has looked.

| Question | Decision | ADR |
|---|---|---|
| Q1 the windows' type | one step over the HUD: 16 / 14 / 13 / 12 / 11, list rows at the controls' size | [0224](../adr/0224-windows-type-one-step-over-the-hud.md) (supersedes 0195's numbers) |
| Q2 a UI scale setting | yes, Auto (half as fast as the window) by default, steps 85-150 % | [0225](../adr/0225-one-ui-scale-setting-auto-grows-half-as-fast.md) |
| Q3 tooltips in play | allowed, to name only (7.2); never help | [0226](../adr/0226-tooltips-name-never-explain.md) (supersedes 0115 in part) |
| Q4 which highlight | the default mark: the primary's standing `focus` edge on every dialog's default (5 intro; amended by the user 2026-12-03); the hover as 5.1 | [0227](../adr/0227-one-highlight-character-list-columns-one-loading-line.md) |
| Q5 the character list's columns | Name, Class and level, Race, Last on, Status; MUME's "retired" shown as its word, not dimmed or sorted last (a rent state; read again 2026-12-03) | [0227](../adr/0227-one-highlight-character-list-columns-one-loading-line.md) |
| Q6 the loading bar in play | one line, 560 wide over the action block, gone 4 s after ready | 0227 |
