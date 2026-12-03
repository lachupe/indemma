---
status: current
checked: 2026-11-12
---
# HUD and window style

The one style guide for the client's UI: palette, type, spacing, window frame, button order and click targets. It comes
from the Fable UI/UX review of 2026-11-12 (live captures on main 88601938c; the review and its pictures are kept on the
desktop in `storage-notes/reviews/fable-ui-ux-2026-11-12*`). Tickets that bring the code to it: FIX.451 (windows in
`Hud.dialog_region()`), FEAT.232 (window ground token), FEAT.233 (theme the base controls), FEAT.234 (one window frame),
FIX.452 (targets), FIX.453 (state colours), FEAT.235 (type scale), FEAT.236 (no colour literals), FEAT.238 (fonts),
FEAT.239 (button order). Where the code and this page disagree, the code is today and this page is the target; a
change to the rules here needs the user's word.

Standing choices that win over this page ([decisions](../decisions/current-project-decisions.md),
[HUD and input](hud-and-input.md)): no play-mode tooltips; a muted, Tolkien-like look; readability over atmosphere; no
window covers the room panel, except the large map (M) (the user, 2026-11-12); the Log's "(auto: ...)" source lines
and the room card's Drawn/Missing lines are wanted and stay (the user, 2026-11-12). Before hiding any text as a
"developer word", check its ticket history and the decisions.

**Palette** (charcoal preset; hex of the existing tokens, plus one new token).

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

**The status line's mood, spellcasting and alertness keep their designed colours** (HUD v1 round 3; the user,
2026-11-12, FIX.453: "The colours need to stand out and be noticeable, even just in the corner of an eye"): on the
bare row normal `mood_normal` green, wimpy/prudent/defensive/thorough `mood_cool` blue, brave/aggressive/berserk and
quick/fast `danger` red, paranoid `danger` (grey `text_dim` while not); a bold mood or a hasty casting sits on a
faint ground of its own colour (0.22) with an edge of it (0.55). Rules (1) and (5) below do not apply to them; their
font, size and everything else follow this page. OB, DB and PB keep their own hues too (`figure_ob` `figure_db`
`figure_pb`, a rise or fall `figure_rose` / `figure_fell`).

**Read at a glance over daylight** (the user, 2026-11-12: "Yes, make them stand out"): the status line's words,
figures and letters and the hero's name carry a 4 px dark outline (`glance_outline`, `HudStyle.glance()`) and stand
on a corner ground, darker rather than brighter ink (the user, 2026-11-12: "Gradually more dark"):
`HudStyle.corner_ground(control, corner, reach_down, alpha, hold, pad, bleed)`, the token `surface_corner`, darkest in
the screen corner the block stands in, running on to the screen's edges there (`bleed`) and easing out over a tail past
the block (`pad`). The figures' freshness fades no lower than 0.72.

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

Rules: (1) three-step states use `good / partial / danger` everywhere (item condition, freshness, follow state,
modes; the status line's mood words excepted, above). (2) `text_dim` only on a ground of alpha 0.6 or more. (3) No colour literal in `src/runtime/hud/` outside
`hud_palette_presets.gd`; a new need is a new token. (4) Every state keeps a word, icon or shape besides its colour
(already the palette's rule). (5) No cool greys or blues outside mana, water on the map, and the map's guild mark.

**Type.** Sizes in `HudStyle`: TINY 10 (key hints, table heads, notes), SMALL 11 (controls, lists), BODY 12
(reading text, input, keeper's words), TITLE 14 (card titles, room name; bold for the room name instead of 15),
WINDOW 16 (every window title), HERO 20 (start screen only). Monospace only for the room flow and the transcript.
Windows take a larger scale (ADR 0195, FEAT.431; the user 2026-11-30: windows only, the in-play HUD keeps the sizes
above): 18 titles, 14 reading text, 13 controls, 12 metadata, 28 px click targets (`HudStyle.WINDOW_*`). Window code
names the HUD's sizes; `HudStyle.window_type()` maps them (`WINDOW_TYPE`) when WindowPlace places the window, the sheet
or a popped-up Godot Window. A window taller than its room scrolls its body (`HudStyle.scroll_body()`), the head and
foot staying. A primary action is named for its outcome, beside what it acts on ("Buy 3" after the count and its
total, "Rent and log off").
Bundle the faces (FEAT.238, after the user's licence yes); until then, name the fallback list instead of bare "monospace".

**Spacing scale:** 4 / 8 / 12 / 16. Window margin 12; card margin 8; between rows 4; between groups 8; between
columns 16. (Today: margins 6-16, separations 0-28, most common 6.) Corner radius: 4 windows and cards, 9 pills.

**Window frame:** head = title (WINDOW, `title`) left, optional head actions, "×" right in a 24x24 hit area; no
"Close" button elsewhere. Tabs are always a TabBar. Foot = right-aligned buttons. In-game windows stand in
`Hud.dialog_region()`. Code: `HudStyle.window_head(title, close, actions)`, margin `HudStyle.WINDOW_MARGIN`
(FEAT.234). Step screens whose dismiss is navigation or names a consequence (start "Cancel", offline "Back", login
"Use the terminal", the profile editor's "Back"/"Cancel") keep that word in the foot and have no "×"; the one-line
prompt has no head. The sheet is one framed window: its tabs are its head's title, then the shown page's actions
(Refresh, Room), then the "×"; its pages have no ground, title or Close. Cards (examine, mob panel, zone card) keep
their TITLE head and get the same "×" (`HudStyle.close_button()`). tests/window_frame_smoke.gd holds it.

**Button order:** [destructive, apart, left] ... [Cancel/Close] [secondary] [Primary]. Primary has the `focus` edge
(the `WindowPrimary` variation); destructive has `danger` text (`WindowDanger`); "destructive" means irreversible
loss only (Quit, Delete, Reset keys), not a costly but confirmed service (Retire) or a reversible one (Disable default).
Enter = primary outside play (where the dialog holds the keyboard: login, account create, profiles, the gag editor's fields,
the start screens); in play the command line keeps Enter and a window takes the mouse and Escape only. Escape = dismiss.
Code: `HudStyle.window_button(button, words, role)` and `HudStyle.window_foot(buttons, destructive)`
(decided by Fable, 2026-11-12, user asleep).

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
minimap, never over the room info panel. FEAT.434's Equipment / Carried switch is gone. The Ground is a labelled drawer ("Ground (4) ▾"). An action names its source, destination and amount before
it goes: the chooser's title names the item, its line "item → destination", its button Wear here, Move here, Pour here
or Give N; Get all names its count and container ("Get all 5 from Pouch"), Grab all its count; Cancel remaining names
the steps left, in `warning`, apart from the sheet's "×". The character sheet leads with name, level, class and vitals,
then "Combat and survival", then "Character"; only a part out of date shows its freshness dot, and a line under the lead
names those parts. tests/inventory_layout_smoke.gd holds it.

**Targets:** 24x24 minimum hit area in play; list rows 20 px; action cells stay 42. The hit area may be larger than
what is drawn (`HudStyle.close_button()`, `hit_floor()`, `pad_to_hit()`). The status line's rows (`Hud.STATUS_HEIGHT`)
and the selected-variables line (Target, Door) are 24 high, every cell at least 24 wide (the user, 2026-11-12,
FIX.452). An exception would be named by `HudStyle.UNDER_FLOOR` with a reason in `TARGET_EXCEPTIONS`; there is none.
tests/hud_targets_smoke.gd holds it.
