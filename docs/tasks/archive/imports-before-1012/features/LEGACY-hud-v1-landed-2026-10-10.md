---
id: "LEGACY-hud-v1-landed-2026-10-10"
kind: "feature"
status: "done"
priority: "P2"
area: "interface"
legacy_id: "LEGACY-hud-v1-landed-2026-10-10"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4167-4235"
---

# HUD v1, landed 2026-10-10

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4167–4235

- **HUD v1, landed 2026-10-10** (hud-v1-s2; docs/specs/hud-v1.md, the mockup archive: captures/hud-v1-2026-10-10/ (git tag docs-archive-2026-10-21)). Left from
  the spec: §4 the room as compact MUME prose; §7 the Ctrl+T full reader and the fading preview log; Cast on the Target ·
  Door line; equipment/alias buttons (no model yet); developer gating; reduced motion; panels still on HudStyle
  constants (they take the palette but don't follow a live switch). The avatars are another thread's (src/hud/avatar_art.gd
  is the hook). Nothing seen on screen yet.
  - Windows under 1280 wide: the user, 2026-10-10: "1280 is the minimum" (a minimum window size of 1280, not set yet).
  - **The user's first look in the game, 2026-10-10 evening** (their words, condensed; HUD v1 follow-up):
    1. "Starting screen took like half a minute without any progress": show progress while the game starts.
    2. "Room info does not follow any guidelines. Shows a lot of info, i think not in developer mode?" and "Roominfo also
       takes too much space on the right side", "Description should be a tooltip": the room as the spec's compact MUME
       prose (§4), developer details only in developer mode.
    3. "There is no gradual window drawing. I'd like lower right corner to be almost fully transparent, though text should
       appear, if it reaches this side."
    4. "The window should also be automatically resizing downwards, when there is space" (the spec's Autoresize).
    5. "The HUD design had specific layout. For secrets. For colours. ... Check the HUD design doc."
    6. "The avatars are all a bit too small, details are lost ... your own avatar could be bigger." The name's position:
       unsure.
    7. "Do show skills, log window, stat window, buttons etc. There should be a way to disable all in menu, but default is
       as in the game. Where is all of it?" (they did not show).
    8. "Minimap could in theory also be transparent? Or almost transparent. Just the actual map be drawn."
    9. "All windows and bars should be attached to the window edges, not floating with some margin."
    10. "Log window should also be almost transparent in Log mode."
    Also from the start log: "OpVectorExtractDynamic is not supported yet" x10 and 1 of 144 shader kinds not made in the
    warm-up (a shader indexing by a variable: likely a floor shader or the avatar circle); "4 hand positions no longer
    match (1 frame_rejected, 3 room_not_in_frame)"; the land fill blocking the main thread 200-390 ms (frames 594-603).
    **Second round (branch hud-v1-r2, 2026-10-10, not seen on screen):** 2 the room as §4's prose (MUME's sentences,
    "Exits: north, [east]", door names under them, the number/Copy/Details under that; the description the name's
    tooltip; the developer's fields only in the Details window), 330-390 px; 3, 8, 10 fading grounds (HudFade), none
    under the minimap; 4 Autoresize downward, per profile; 5 secret doors left out of the exits line while shut, named
    under it; 7 the parts shown in the game or not, View › HUD panels hides them (they were hidden by design until
    MUME's Char.Vitals came, not by a saved setting); 9 regions on the window's edges; the capture mark and the log
    header's collector words are the Developer menu's; the shader warning (vectors indexed by a variable, rewritten).
    1, 6 and 11 (start progress, larger portraits, wrapped names) in branch hud-v1-r2-b.
    - Open questions: (a) the player's name above the bars beside the portrait, as the mockup has it, kept: is that
      where the user wants it? (b) how transparent is "almost"? Now the room's ground 0.55 at its corner, the log's 0.30,
      the lower right's 0.16, the minimap none (HudFade's *_ALPHA). (c) colours: the default stays the user's
      "charcoal, parchment and metal" of 2026-10-10 over the mockup's cool near-black, white and #ffd166 gold
      ("classic" is nearer the mockup): should the default follow the mockup after all?
    - Not done: room font size and normal height controls (§4 per profile: only Autoresize is), the reduced-motion
      setting (none exists), the room's entity hit regions beyond one row per figure (rows never wrap).
  - **The user's second look, 2026-10-10 evening (HUD v1 round 3, branch hud-v1-r3, not seen on screen):** 1 the stats
    panel as the mockup (bottom up: system buttons, equipment buttons, a rule, the modes, "OB 60 · DB 42 · PB 55"); 2
    equipment quick buttons (Sword, Shield, Travel gear; a right click edits word and command, kept per character); 3
    and 12 the system strip as framed buttons; 4 the modes as bare words, a click opens every value and a pick sends
    `change mood|spellcasting|alertness <word>`, bold moods and quick/fast casting highlighted warm; 5 alertness drawn
    only while not normal, its room kept; 6 a N/S needle on the minimap turning with the camera (FPS and orbit); 7 the
    portrait 16 px further left; 8 a mage's starter cells, Ennor's own spells (data/ui/skills.json `starters`); 9
    "Target: … Door: …" over the cells; 10 the picture picker (right click a cell, or click an empty one); 11 F1-F12
    are the twelve cells (attack/bash/assist/rescue lose their F keys; KeyMap preset "classic" brings them back); 13
    MMapper's link and the role under the minimap; 14 the log's header (collecting, the expand button) gone, Ctrl+T
    only; 15 Ctrl+T opens the log wider too (up to 48% of the width, clear of the action block); 16 the prioritised
    Log in play (ranked lines while Session.State has `log`, the full stream otherwise and in Ctrl+T's reader; route
    `screen` lines float; a right click on a Log line opens LogRuleEditor).
    - Open questions: (a) ANSWERED 2026-10-10, the user: "One click opens menu. bindings are for speed": keep the
      list on one click; quick swaps belong on key bindings. (b) the equipment
      defaults (`wield sword`, `wear shield`, `wear all`) are plain MUME commands, not his powwow aliases: which three
      should they be? (c) ANSWERED 2026-10-10, the user: "Slots F1–F12": every character starts on the slot plan (F1-F12 the
      twelve cells), not on the "classic" preset, which stays only for whoever picks it. (d) ANSWERED 2026-10-10: "Skills do
      not matter atm, just testing": the guessed starters stay. (e) ANSWERED 2026-10-10: "Just do normal and paranoid
      for now". (f) the system strip as framed buttons: the user "will check the buttons".
  - **Round 4 (branch hud-v1-r4, 2026-10-11, not seen on screen):** the room's name bold and two sizes up, the exits
    line a size up in the title colour, the doors' line, number, Copy and Details quieter; a known door, secret or not,
    on the exits line again ([west] shut, (west) open; the panel's lowercase, as MUME writes it; the user wrote
    "[West]"); the hero frame over the room panel by 1.5 portraits, the room's lines beside it stopping short of it
    (InfoBar.set_cover()); no XP bar on it; the scroll bars of the room's lists and the log on the left; the prompt's
    flags as its capital letters C R S W (H while hidden); "Wimpy N" after OB/DB/PB (the HP bar's mark was there).
    - Open: R against S in the prompt's order, and H's place, were not in the logs (C R S W H used); people's sentences
      beside the portrait are cut ("fightin…"): wrap them, or shrink the overlap? Is the lowercase [west] right?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
