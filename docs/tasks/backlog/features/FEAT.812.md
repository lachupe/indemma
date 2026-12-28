---
id: "FEAT.812"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "ui"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The corner is wider and leaves the action block clear at 1280x720 and 1920x1080; every icon reads at its size; a player's card offers Whois"}
topic_plan: "self"
fast_check: "tests/hud_lower_right_smoke.gd"
deep_check: "tests/character_sheet_smoke.gd"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs", "Live-session-bugs"]
landed: "3d625771408e 2026-12-28"
landed_work: "3d625771408e"
review: {"reviewer": "hardening-review", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "747269820ab7", "verdict": "land", "check": ["bottom_bars_smoke"], "remaining": "the user's look at the corner and the seven icons", "source": "<storage>/readings/hardening-five-1227/review-798-812.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "landed": "3d625771408e 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.812 — Lower-right HUD: grouped SystemButtons, Group button, wider StatusCorner, separate XP/TP rows, icon audit, and Abandon/Whois room actions
## Goal and scope

Request: the user, 2026-12-27 (exact words):
- "We need some grouping, we also need grouping for the right lower section, i guess"
- "Where is the group button? I think we need one, to quickly open it"
- "Actions on others, most popular: group, follow, abandon"
- "Lower right can use more horizontal space as well."
- "And double check the icons, if they are clear and make sense."
- "I did not like the xp and tps lines being in one line btw"

Outcome: polish the lower-right HUD (`StatusCorner` / `SystemButtons`) and room figure actions:
1. **Group `SystemButtons` (`src/runtime/hud/system_buttons.gd`) with thin vertical dividers** (matching `TopStrip` style) into 4 logical groups:
   - **Character:** `Info · Inventory · Skills · Trophies`
   - **Social & World:** `Comms · Group · World · News` (add **Group** button opening `GroupWindow`, reserve **World** slot for `FEAT.801`, update **News** tooltip to `"News, Boards & Help"` so `help` is discoverable)
   - **Room Services:** `Trading · Inn · Guild`
   - **Account:** `Account · Profile`
2. **Widen lower-right `StatusCorner` horizontal space (`src/runtime/hud/hud.gd`):** increase `corner_width` budget (currently `clampf(size.x * CORNER_SHARE, 240.0, 420.0)`) so the grouped system buttons, stats, and progress bars have comfortable horizontal room without crowding the action block.
3. **Separate XP and TP bars onto two stacked rows (`src/runtime/hud/status_corner.gd`):** replace the side-by-side single-row `progress_row` (`xp_bar` + `tp_bar`) with two distinct full-width rows (XP bar over TP bar).
4. **System icon audit (`assets/ui/icons/system/*.svg`):** review all 11 existing SVGs (`account`, `comms`, `guild`, `info`, `inn`, `inventory`, `news`, `profile`, `skills`, `trading`, `trophies`) for immediate readability and distinctness, revise any unclear ones, and add crisp icons for `group.svg` and `world.svg`.
5. **Popular actions on others (`src/runtime/hud/subject_verbs.gd`):** alongside existing `Group` and `Follow / Unfollow`, add **Abandon** (for followers/mounts) and **Whois** (for players, opening `FEAT.801`'s `whois` view when available).

Exclusions: World / Intel dialog contents (`Who`, `Where`, `Maps`, `Weather`, `Quests & Achievements`, `Field Intel`) live in `FEAT.801`.
Depends on: none (can ship ahead of or alongside `FEAT.801`).
Constraints: preserve `ADR 0491` (windows keep room and controls in view) and `hud.repaint` fact (no new `_process` in HUD files).

Fact and owner: to assign when scoping the implementation (`tools/facts.py who`).

## Acceptance

- Lower-right `SystemButtons` are visibly separated into 4 groups with thin dividers and include a working **Group** button (`#window group`) and `"News, Boards & Help"` tooltip.
- Lower-right `StatusCorner` has a wider horizontal budget while keeping the action block clear at 1280×720 and 1920×1080.
- XP and TP progress bars render on two separate stacked lines in `StatusCorner` (not side-by-side).
- Every `assets/ui/icons/system/*.svg` icon is audited for clarity/distinctness, plus new `group.svg` (and `world.svg` for `FEAT.801`).
- Clicking another player/follower in the room offers **Group**, **Follow / Unfollow**, **Abandon** (for followers/mounts), and **Whois** (for players).

## Validation

- Godot smokes covering `SystemButtons` grouping & **Group** button, `StatusCorner` stacked XP/TP rows and width at 1280×720 and 1920×1080, and `SubjectVerbs` (`Abandon`, `Whois`).
- `tools/quick_gate.sh --landing` and user visual look at the lower-right HUD and icons.

## Decisions and evidence

- 2026-12-27: user review of lower-right HUD and room actions alongside `FEAT.801`.
- Related tickets: `FEAT.801` (*World / Intel dialog*), `FEAT.492` (*Group window*).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: audit `assets/ui/icons/system/*.svg` and implement `StatusCorner` / `SystemButtons` / `SubjectVerbs` updates
Blockers / unverified: none

## Scope change 2026-12-27

The Social & World group of part 1 (Comms, Group, World, News) moves to the button column of FEAT.832 (the user, 2026-12-27). The rest stands.

## Note 2026-12-28

Built; joint branch feat/hardening-five-1228 @ 4af3c9db5a (FEAT.798, FEAT.812 with FIX.2123, one test timing commit). Tests and one fresh review running. Notes: <storage>/readings/hardening-five-1227/FEAT.812.md

## Independent review 2026-12-28 · 747269820ab7 · hardening-review

- reviewer: hardening-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 747269820ab7
- verdict: land
- check: bottom_bars_smoke
- remaining: the user's look at the corner and the seven icons
- source: <storage>/readings/hardening-five-1227/review-798-812.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
