---
id: "FIX.2096"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Status icons: the scroll, and a wound that stays"
verification: {"scenario": "No tooltip repeats its control's word and greyed window controls say why"}
topic_plan: "self"
fast_check: "tooltips_smoke"
deep_check: "landing gate"
stage: "handed-over"
branch: "fix/hud-reds-1227@6b38fdad32"
worktree: "dreamy-mclean-8271e7"
stage_note: "hud_palette, effects_strip, tooltips, architecture, bottom_bars and group_frames smokes pass on the rented machine"
assignment: {"session": "796d62fe-de2e-46c6-b48e-f342f1865d82", "name": "Status icons: the scroll, and a wound that stays", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "dreamy-mclean-8271e7", "branch": "fix/hud-reds-1227@6b38fdad32", "started": "2026-12-27T15:23:34Z"}
implementers: ["796d62fe-de2e-46c6-b48e-f342f1865d82", "Status icons", "Status icons: the scroll, and a wound that stays"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "6b38fdad3260", "verdict": "land", "check": ["tooltips_smoke", "action_buttons_smoke", "char_create_wizard_smoke", "discovery_options_smoke", "login_dialog_smoke"], "source": "<storage>/reviews-1227/review-hud-reds.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2096 — tooltips_smoke is red on main: five button tooltips repeat their word, 11 disabled controls give no reason (ceiling 9)
## Goal and scope

Request: found by the landing gate's smokes on 2026-12-27, no request in game
Outcome: No tooltip repeats its control's word; action cells have no tooltip in play.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No tooltip repeats its control's word; action cells have no tooltip in play.
- A greyed control in the login, new-character and discovery settings says why. No ceiling is raised.

## Validation

- `tests/tooltips_smoke.gd`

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

### Evidence, 2026-12-27

- Red on main `049c22b380` and on `integration/client-fixes-1227` @ `6bd7f906d4`, two of its checks: "no tooltip repeats its control's words" (Kill, Open and others in `HudLayer/BottomBars/FightRow/SkillCells/Skills`) and "disabled controls without a reason: 11, ceiling 9" (among them the mode letters of the command row).
- Wanted: each of those tooltips says something its button does not, or goes; each disabled control says why. The ceiling is not raised.
- Run: `<storage>/rented/results/probe-joint-smokes-1227-1227-152036-3048799` on arch.

## Independent review 2026-12-27 · 6b38fdad3260 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 6b38fdad3260
- verdict: land
- check: tooltips_smoke, action_buttons_smoke, char_create_wizard_smoke, discovery_options_smoke, login_dialog_smoke
- source: <storage>/reviews-1227/review-hud-reds.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
