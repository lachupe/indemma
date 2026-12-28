---
id: "FIX.2089"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "hud_palette_smoke passes with its checks unchanged"}
topic_plan: "self"
fast_check: "hud_palette_smoke"
deep_check: "landing gate"
implementers: ["796d62fe-de2e-46c6-b48e-f342f1865d82", "Status icons", "Status icons: the scroll, and a wound that stays"]
landed: "adadac97d56e 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "6b8b9fde66d3", "verdict": "land", "check": ["hud_palette_smoke"], "source": "<storage>/reviews-1227/review-hud-reds.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "adadac97d56e 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2089 — The armour name keeps the old palette's colour after a palette switch
## Goal and scope

Request: found by the landing gate's smokes on 2026-12-27, no request in game
Outcome: The armour name in the status corner takes the new palette's colour as soon as the palette is changed.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The armour name in the status corner takes the new palette's colour as soon as the palette is changed.
- No control in the HUD shows the palette before after a switch.

## Validation

- `tests/hud_palette_smoke.gd`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Found 2026-12-27

hud_palette_smoke is red on main 049c22b380 and on the joined client fixes: stats_bar.gd, StatsBar/ARMOUR font_color shows westmarch's text_dim after the switch to imladris. Read in the code, not tried: StatsBar.use_compact() writes the names' colours once and nothing writes them again after a switch; the armour name with text_dim came with 9f0c9c5729. Found beside FIX.2075, whose change does not cause it.

## Independent review 2026-12-27 · 6b8b9fde66d3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 6b8b9fde66d3
- verdict: land
- check: hud_palette_smoke
- source: <storage>/reviews-1227/review-hud-reds.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
