---
id: "FEAT.801"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "ui"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Maps and Weather in the toolbox column open their view with MUME's reply; whois shown in a structured card"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke, menu_smoke"
deep_check: "landing gate"
landed: "2a18ca6d1377 2026-12-28"
landed_work: "2a18ca6d1377"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs", "Live-session-bugs"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["info_window_smoke"], "remaining": "the user's look at the whois card", "source": "storage/topics/bugfixing-1224b/review-independent-112.md", "landed": "2a18ca6d1377 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.801 — World / Intel dialog (HUD button: Who/Whois, Where, global & darkness maps, Weather, Quests & Achievements, Field Intel)
## Goal and scope

Request: the user, 2026-12-26 & 2026-12-27 (exact words):
- 2026-12-26: "Add tickets to add quick reading of who. button somewhere which shows quick dialog, where you can click on a name and tell or do a \"whois\". We also need to show whois somehow. also in same ticket"
- 2026-12-27: "I found out who is already showing up, there iw just no button anywhere. We need to thing about how to do that, where to put it."
- 2026-12-27: "1 agreed. place who, where, map global, map global darkness, may be weather also. What else?"
- 2026-12-27: "time and moon phase (see mmapper) go to minimaps time / quests and achievements - correct! / help is already somewhere, but we dont have a button, right?"

Outcome: a **World / Intel** button placed next to **Comms** in `SystemButtons` (grouped with `Comms · Group · World · News` per `FEAT.812`), opening a tabbed quick dialog covering MUME's world/player status queries:
1. **Who & Whois:** populated via quiet `who` read (plus optional group filter chips like `all`, `newbies`, `rangers`, `legends`). Clicking any player name offers **Tell** (opens tell prompt addressed to that player) and **Whois** (runs quiet `whois <name>`). Structured `whois <name>` display (word-spelled ages, height/weight, fellowship/bio, reroll/reset lines, wrapped continuations) shown inside/beside the dialog whether triggered from the list, a room figure (`FEAT.812`), or typed directly, while staying out of the Log (`CharLinesTracker` already tags `whois` as `INFO` in `indemma-libs`).
2. **Where:** zone/group players (`where`), with the same clickable **Tell** / **Whois** actions.
3. **Maps:** quick read views for `map global`, `map global darkness`, and local `map`.
4. **Weather:** current sky/weather conditions (`weather`). *(Time and moon phase stay on the minimap's `MapClock`, not duplicated here.)*
5. **Quests & Achievements:** `quests` and `achievements` view (superseding part 3 of `FEAT.489`).
6. **Field Intel (`Track`, `Locate`, `Scout`):** folds in or links cleanly with existing `SkillIntelWindow` (`src/runtime/hud/skill_intel_window.gd`), which previously had no HUD button.

Exclusions: `time` and moon phase stay on `MapClock` (minimap); MUME `help` stays inside `GlobalReaderWindow` (`News, Boards & Help` button); MUME `change` settings tab and `beep` stay in `FEAT.489`; lower-right `SystemButtons` grouping, `Group` button, wider `StatusCorner`, separate XP/TP rows, icon audit, and room `Abandon`/`Whois` actions are in `FEAT.812`.
Depends on: none (`who` quiet capture already exists in MMapper; `where` quiet capture is one row in MMapper `QuietCapture.cpp`; `whois` block tagging is in `indemma-libs` `feat/log-proofread-1226`, and structured `whois` field parsing belongs in `indemma-libs` `mumetext`).
Constraints: nothing is sent without a click; keep `whois` output out of the Log.

Fact and owner: to assign when scoping the implementation (`tools/facts.py who`).

## Acceptance

- A **World** button in `SystemButtons` (beside `Comms`) opens the World / Intel dialog.
- **Who** and **Where** list players with click actions for **Tell** and **Whois**; `whois <name>` renders in a structured UI view and stays out of the Log.
- **Maps** (`map global`, `map global darkness`, local `map`), **Weather**, **Quests & Achievements**, and **Track / Locate / Scout** are reachable from the dialog without duplicating `time`/moon (which stay on `MapClock`) or `help` (which stays in `GlobalReaderWindow`).

## Validation

- Godot smoke covering the World button/dialog, Who/Where Tell & Whois click actions, structured `whois` display, and tabs.
- `mumetext` parser unit test covering real `whois` samples (word-spelled ages, height/weight, reroll/reset, fellowship/bio, wrapped lines).
- `tools/quick_gate.sh --landing` and user look at the HUD button and dialog.

## Decisions and evidence

- 2026-12-26: user requested quick `who` + `whois` dialog during log/gag proofreading review.
- 2026-12-27: user discovered `who` already popped `SkillIntelWindow` with no HUD button; agreed to dedicated **World** button beside `Comms` holding `who`, `where`, `map global`, `map global darkness`, `weather`, `quests & achievements` (and `Field Intel`), keeping `time` & moon phase on the minimap's `MapClock` and `help` in `GlobalReaderWindow`.
- Related tickets: `FEAT.489` (*Small MUME views*), `FEAT.812` (*Lower-right HUD grouping, Group button, wider StatusCorner, separate XP/TP rows, icon audit, Abandon/Whois room actions*).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: scope and implement World / Intel dialog + `mumetext` structured `whois` parser
Blockers / unverified: none

## Scope change 2026-12-27

The World button of this ticket is replaced by the button column of FEAT.832 (the user, 2026-12-27), which also brings Quests and Achievements. Who, Where and Whois came with feat/who-where-tell-1227. Left here: weather, the maps, structured whois.

## Independent review 2026-12-28 · 47e3b9612a46 · hardening-review

- reviewer: hardening-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 47e3b9612a46
- verdict: land
- check: info_window_smoke, protocol_decoder_smoke, net_fuzz_smoke, indemma-libs:TestCommandFlow
- remaining: lands with the library pin; weather and maps buttons by Hardening tickets; the user's look at the card
- source: <storage>/readings/hardening-five-1227/review-801.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: info_window_smoke
- remaining: the user's look at the whois card
- source: storage/topics/bugfixing-1224b/review-independent-112.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
