# Compact HUD icons

Original SVG drawings made for Indemma. No downloaded icon pack, external artwork,
font glyphs or raster-generation service is used. The SVGs are the editable sources;
Godot can import them as Texture2D assets. Transparent backgrounds, parchment ink
(`#e6d9b0`) and restrained strokes match the existing Details icon.

| Asset | Meaning | Nominal size | Request |
|---|---|---|---|
| `room_details.svg` | Inspect room details (magnifier/text) | 16 px | FEAT.26 |
| `copy.svg` | Copy the displayed room map id (overlapping sheets) | 16 px | FEAT.27 |
| `instance.svg` | Room info: the room is in an instance (arched doorway) | 16 px | the user, 2026-10-18 |
| `miniature.svg` | Room info: the room is in a miniature (small house in a cell's corners) | 16 px | the user, 2026-10-18 |
| `legend_home.svg` | Room info: the room is in a legend's home (small door under a star) | 16 px | the user, 2026-10-18 |
| `move.svg` | Movement equipment role (boot/motion marks) | 24 px | FEAT.27 |
| `defense.svg` | Defensive equipment role (shield) | 24 px | FEAT.27 |
| `offense.svg` | Offensive equipment role (sword) | 24 px | FEAT.27 |
| `casting.svg` | Casting equipment role (wand/spark) | 24 px | FEAT.27 |
| `system/account.svg` … `system/guild.svg` | The lower right's system buttons: Account (head and shoulders), Inventory (pack), Info (sheet), Skills (open book), Trading (balance), Inn (bed), Guild (banner); white strokes, tinted by the button (`text`, `focus` under the pointer) | 16 px | UX review 2026-12-03, finding C5 |
| `system/who.svg`, `system/whois.svg`, `system/achievements.svg`, `system/quests.svg`, `system/track.svg`, `system/scout.svg`, `system/info.svg` | Redrawn so that no two system buttons share a picture and each reads at 16 px: Who (a person beside a list), Whois (a person and a question mark), Achievements (medal), Quests (scroll), Track (paw print), Scout (eye), Info (sheet with one portrait and two lines); drawn by hand as SVG for Indemma, no external source | 16 px | FEAT.812, 2026-12-27 |
| `system/war.svg` | The column's War button: two crossed swords; white strokes, tinted by the button; drawn by hand as SVG for Indemma, no external source | 16 px | FEAT.918, 2026-12-30 |
| `buttons/aggressive.svg` | Aggressive mood (crossed swords) | 16 px | FEAT.46 icons |
| `buttons/wimpy.svg` | Wimpy mood (feather) | 16 px | FEAT.46 icons |
| `buttons/berserk.svg` | Berserk mood (flame) | 16 px | FEAT.46 icons |
| `buttons/wimpy-hp.svg` | The wimpy setting (heart over a dashed line) | 16 px | FEAT.46 icons |
| `buttons/bash.svg` | Bash (striking shield) | 16 px | FEAT.46 icons |
| `buttons/rescue.svg` | Rescue (shield before a figure) | 16 px | FEAT.46 icons |
| `buttons/flee.svg` | Flee (arrow out of a door) | 16 px | FEAT.46 icons |
| `buttons/swap.svg` | Weapon swap (sword, exchange arrows) | 16 px | FEAT.46 icons |
| `buttons/recall.svg` | Recall (house, homeward spark) | 16 px | FEAT.46 icons |
| `buttons/cast.svg` | Cast (burst of light) | 16 px | FEAT.46 icons |

The FEAT.27 artwork was prepared on 2026-10-13 and wired in the same round: `copy.svg`
replaces the room card's "Copy" word on the title line (FEAT.27), and the role glyphs stand
beside the equipment buttons' item pictures (those placeholder buttons were removed on 2026-12-03; the glyphs stay
offered to the alias buttons). `casting.svg` prepares the requested role but
has no Casting button and no equipment swap command.
The `buttons/` glyphs were drawn on 2026-10-16 after the user's first live play-test, for the
alias row in the stats corner (AliasButtons): a button may carry one, picked in Keys and aliases ›
Buttons and kept in buttons.txt as `#button -icon NAME label=command`. The user chose line glyphs
in this style over the generated painted skill art. The four role glyphs above are offered too.
Same origin as the rest of this folder: drawn by hand as SVG for Indemma, no external source.

Keep accessible names/action descriptions when wiring icon-only controls; the Godot build
in use has no Control.accessible_name, so a tooltip carries the word.

Use the existing HudStyle button grounds/hover/pressed states. Keep icons within
their nominal size (or an integer multiple), and validate at 16/24 px against the
actual HUD background. Do not bake button backgrounds or labels into the icons.
The request and acceptance live in [FEAT.27](../../../docs/tasks/backlog/features/FEAT.27.md);
window behavior defects are in [FIX.149](../../../docs/tasks/backlog/fixes/FIX.149.md).

Local rendered preview: `/home/db/mume/storage/room-ui-followup-2026-10-13/buttons-preview.png`.
The preview is an artwork/placement proposal, not a screenshot of implemented UI.
