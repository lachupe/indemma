---
id: "FEAT.895"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI"
verification: {"scenario": "Lookup window opens in the lower-right corner beside the toolbox column, sits clear of Communications when both are open, and Whois prompt never overlaps its title"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke, info_window_smoke, comms_window_move_smoke"
deep_check: "landing gate"
track: "UX & UI track"
review: {"reviewer": "indemma-reviewer-d555cba9", "day": "2026-12-29", "sha": "5b74f27e13ab", "verdict": "land", "check": ["wave4_dialogs_smoke", "info_window_smoke"], "source": "storage/topics/ux-ui/review-lookup-right-1229.md", "topic": {}, "recorded_by": "140bbc14-855d-4f52-bd66-7b31a4632148"}
implementers: ["140bbc14-855d-4f52-bd66-7b31a4632148", "UX & UI", "UX & UI (140bbc14)"]
stage: "handed-over"
branch: "feat/lookup-window-right-1229@5b74f27e13ab537752d3bf747b8973fa6bc2bd95"
worktree: "mume3d-lookup-right"
stage_note: "ADR 0593; review LAND; quick_gate --landing PASSED on vast-9950x; NO BAKE"
assignment: {"session": "140bbc14-855d-4f52-bd66-7b31a4632148", "name": "UX & UI", "machine": "archalpha", "worktree": "mume3d-lookup-right", "branch": "feat/lookup-window-right-1229@5b74f27e13ab537752d3bf747b8973fa6bc2bd95", "started": "2026-12-29T10:06:12Z"}
---

# FEAT.895 — Open the lookup window beside the right column like Communications, without overlap
## Goal and scope

Request: the user, 2026-12-29, on `storage/topics/ux-ui/corner-1229/1-lookup-window-place.png`:
> "Open the wndow to the right, where communication window also opens up"

Outcome: `SkillIntelWindow` opens in the lower-right corner beside the toolbox column (`Hud.corner_region()`), matching `CommsDrawer`. When `CommsDrawer` is also open and intersects that corner, `SkillIntelWindow` shifts left (or above if narrow) so the two never overlap. `PromptField` (the Whois name box) lifts above `SkillIntelWindow` when open so it does not cover the window's title.

Depends on: FEAT.877.
Constraints: ADR 0593 (revising ADR 0433 clause 4 in part; clauses 1–3, 5 and background-window / Escape rules stay unchanged).

Fact and owner: `SkillIntelWindow` default placement is owned by `Hud.place_text_overlays()` and `SkillIntelWindow.default_rect()`.

## Acceptance

- Opening `SkillIntelWindow` (`Who`, `Where`, `Quests`, `Achievements`, `Track`, `Locate`, `Scout`, `Whois`) with `CommsDrawer` closed places it in the lower-right corner beside the toolbox column (`Hud.corner_region()`), clear of Log, bars, minimap, and toolbox.
- With both `CommsDrawer` and `SkillIntelWindow` open, they do not overlap; closing `CommsDrawer` returns `SkillIntelWindow` to `corner_region()`.
- Opening `Whois` (`PromptField` + `SkillIntelWindow`) does not overlap `SkillIntelWindow`'s title, both with `CommsDrawer` closed and open.
- Dragging and resetting position on `SkillIntelWindow` still work.

## Validation

- `tests/wave4_dialogs_smoke.gd`
- `tests/info_window_smoke.gd`
- `tests/comms_window_move_smoke.gd`
- `tools/quick_gate.sh --landing`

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

## Independent review 2026-12-29 · 5b74f27e13ab · indemma-reviewer-d555cba9

- reviewer: indemma-reviewer-d555cba9
- day: 2026-12-29
- sha: 5b74f27e13ab
- verdict: land
- check: wave4_dialogs_smoke, info_window_smoke
- source: storage/topics/ux-ui/review-lookup-right-1229.md
- recorded_by: 140bbc14-855d-4f52-bd66-7b31a4632148
