# 0489 — Three palettes with Westmarch the default, thin side-aware window ornaments, and three shipped fonts
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-12-09 to 2026-12-12)   Decided by: the user; details marked "adviser's" by an adviser
Tags: hud, ui, palette, theme, fonts, settings, guide, assets   Tickets: FEAT.493, FEAT.442
Replaces: 0301, 0341, 0342

## Evidence
- 2026-12-04: "make westmarch default offer 3 for selection".
- 2026-12-12: "Ornament for the windows? Small little tolkien touches? May be white side vs dark side,depending on the character?" "I like clean split in the interfaces." Fonts: "A role 1 Red book", "B role 2 Fira Sans", "C Role 3 Jetbrains Mono", "all need to be shipped".

## Decision
**Palettes**
1. Westmarch (default), Imladris and Gondor, in that order, as files in `data/ui/themes/`. Each meets the contrast and colour-blind floors of `data/ui/tokens.json`; none is exempt. (from 0301) A kept choice of "Claude", "charcoal" or "Classic (cool grey)" reads as Westmarch. A user palette in `user://themes` loads after the three. (from 0301)
2. A palette is chosen from preview cards side by side, each a small window in its own colours with its name and a line: in the first-start guide and in Settings, Interface, under Appearance (adviser's). It applies at once and is kept. (from 0301)
3. The minimap's mapper inks are the same in all three. No copy of a palette's colours stands in code; tests read the live tokens (adviser's). (from 0301)
4. Surfaces are a three-tier ramp with distinct `surface_well`, `surface_window`, `surface_raised`, `button_primary` and `ornament_dark` tokens. (from 0342)

**Ornaments**

5. Subtle, drawn by code in the border's muted metal tokens: never bright `focus` or loud red, no textures, crisp at every UI scale. (from 0342)
   - Free Peoples: 4 px corners, a 1 px inner hairline (4.5 px inset, 28 % alpha), corner ticks with 2.2 px dots, a 4 px diamond knot on the title rule.
   - Dark Side (Orcs, Trolls, Black Númenóreans): 2 px corners, a recessed cold-iron seam, chamfered corner ticks with rivets, a narrow iron spear-diamond on the title rule.
6. Settings, Interface, Window ornaments: Auto (the character's side, from its one owner `FriendRules.side`; the default), Free Peoples, Dark Side, Off. (from 0342)
7. No frame levels (Plain, Ruled, Ornate), no red initial. (from 0301)

**Settings window and menu block**

8. Settings has a recessed `surface_well` category rail with one active highlight; its left edge is `EDGE_PAD` right of the Avatar and Log column, a row is at most 680 px wide, and it runs down to the bottom band less the margin. (from 0342)
9. The top-right utility cluster (sound strip, menu, clock) stands on a dark `surface_dense` ground with a 1 px `outline` border. (from 0342)

**Fonts**

10. Three OFL families ship with licence texts and provenance rows. (from 0341)
    - Titles, room names, window headers: Spectral SemiBold and Bold.
    - Interface, controls, tabs, lists: Fira Sans Regular, SemiBold and Bold.
    - Log, Transcript, stat peek, commands: JetBrains Mono Regular and Bold.
11. DejaVu Sans Mono ships only as the sealed symbol fallback; no control queries system fonts. Bold uses the real shipped cuts. (from 0341)

## Why
Thin corners and dividers give windows Middle-earth character without costing space or legibility. (0342) Bundled fonts render alike on every platform. (0341)

## Consequences
Type sizes and UI scale: ADR 0491. Colours and states: docs/current/ui-style.md 3 and 5; 0227 holds the highlight.

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0301 | 1, 2, 3, 7 | "No ornaments" and "no head rule": 0342. The slide show's cards: docs/current. |
| 0341 | 10, 11 | Nothing. |
| 0342 | 4, 5, 6, 8, 9 | Nothing. |
