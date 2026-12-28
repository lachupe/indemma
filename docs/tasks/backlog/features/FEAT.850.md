---
id: "FEAT.850"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Use an observed shield and sanctuary cast, a stored duplicate, a blind and a charm, then remove and reset"}
topic_plan: "self"
fast_check: "stat_peek_smoke"
deep_check: "effects_strip_smoke and indemma-libs TestCommandFlow"
review: {"reviewer": "hightimers", "model": "Codex high", "day": "2026-12-28", "sha": "c37b55dc12", "verdict": "land", "check": ["stat_peek_smoke", "effects_strip_smoke", "group_frames_smoke", "indemma-libs:TestCommandFlow"], "source": "storage/readings/indemma-info/timers2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "codex-timers"]
stage: "handed-over"
branch: "feat/spell-timers-1228@c37b55dc12"
worktree: "mume3d-spelltimers"
stage_note: "Pair with indemma-libs feat/stored-spells-1228 @ 5588d4d61b241c815732159dd34e25b53f6c8dde. Arch landing gate passed 16 suites, 9 core suites passed."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-spelltimers", "branch": "feat/spell-timers-1228@c37b55dc12", "started": "2026-12-28T09:30:30Z"}
---

# FEAT.850 — Show spell timers on character effects and the stat peek, track targets and group sanctuary
## Goal and scope

User, 28 December 2026, following the MUME Cockpit comparison

> And spell timers!
> Please, go on implementing esp. timers part is important. Where do we show it?

## Acceptance

- Show remaining personal durations on avatar icons and in the stat peek. Distinguish community estimates from learned timings.
- Show a local timer overview without a network request. Include stored spells, blindness on others, charms and sanctuary on group members when supported by evidence.
- A flag or a late snapshot must never invent a start. A confirmed expiry, removal or renewal wins. Keep other characters separate and clear on logout.

## Validation

effects_strip_smoke, stat_peek_smoke, group_frames_smoke, protocol_smoke, net_fuzz_smoke and indemma-libs TestCommandFlow and TestCombatLines. Check the first live group cast, stored spell recall and expiry during normal play.

## Decisions and evidence

Use existing MMapper packages, the prior per-character samples and the cited community table (ADR 0184). An on-demand view avoids taking more permanent HUD space. No automated casting or additional polling.

## Handoff / resume

Client feat/spell-timers-1228 plus indemma-libs feat/stored-spells-1228. Review notes in storage/readings/indemma-info.

## Independent review 2026-12-28 · c37b55dc12 · hightimers

- reviewer: hightimers
- model: Codex high
- day: 2026-12-28
- sha: c37b55dc12
- verdict: land
- check: stat_peek_smoke, effects_strip_smoke, group_frames_smoke, indemma-libs:TestCommandFlow
- source: storage/readings/indemma-info/timers2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
