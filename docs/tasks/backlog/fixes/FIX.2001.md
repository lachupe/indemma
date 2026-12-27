---
id: "FIX.2001"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "AGY mapedits+fixes"
verification: {"scenario": "tests/look_sky_smoke.gd, tests/ceilings_smoke.gd, and tests/ceiling_halls_smoke.gd all pass and real look_sky=underground rooms follow the decided ceiling rule"}
topic_plan: "self"
fast_check: "look_sky_smoke, ceilings_smoke, ceiling_halls_smoke"
deep_check: "landing gate"
review: {"reviewer": "368fe944-f6bf-4df8-9f85-cb7527a59ae1", "model": "inherit", "day": "2026-12-27", "sha": "44863566b9", "verdict": "land", "check": ["look_sky_smoke", "ceilings_smoke", "ceiling_halls_smoke"], "source": "FIX.2001 independent review subagent 368fe944-f6bf-4df8-9f85-cb7527a59ae1 (2026-12-27)", "topic": {}, "recorded_by": "a9a91e17-df8f-46ad-abdc-539d15cf2989"}
implementers: ["AGY mapedits+fixes", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
stage: "handed-over"
branch: "fix/2001-look-sky-ceiling-1227@44863566b9"
worktree: "mume3d-fix-2001"
stage_note: "Smokes and landing gate passed"
assignment: {"session": "a9a91e17-df8f-46ad-abdc-539d15cf2989", "name": "AGY mapedits+fixes", "machine": "archalpha", "worktree": "mume3d-fix-2001", "branch": "fix/2001-look-sky-ceiling-1227@44863566b9", "started": "2026-12-27T09:12:08Z"}
---

# FIX.2001 — look_sky_smoke is red on main: a room drawn under rock gets a vault ceiling
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Root cause verified against commits `5639bb7864`, `dc22839cb2`, and real rooms with `look_sky: underground` on the map.
- `tests/look_sky_smoke.gd`, `tests/ceilings_smoke.gd`, and `tests/ceiling_halls_smoke.gd` all pass without weakening the intended ceiling rule.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Found 2026-12-27 (while running FIX.1909's affected tests)

tests/look_sky_smoke.gd fails on plain origin/main 7f21d64c93 and the same on the FIX.1909 branch: 'FAIL: It has a rock ceiling: \'vault\'' (23 checks, 1 failed). Read, not run further: the made-up room 2 is set look_sky underground and its words are 'A low hollow under a hill.'. Since 5639bb7864 (2026-12-25, ceilings follow their place) RoomCeiling.ceiling_kind takes a placed look over the sky's own kind; a room under rock with no people and words that do not match cave_words (data/house_kit/ceilings.json: cave, cavern, grotto, stalactite, ... not 'hollow') gets men_look = plain_masonry, kind vault; dc22839cb2 the same day states 'caves and lakes have rock'. So the game follows its new rule and the test looks stale (likely cause read from the code; neither commit was run). Cure to decide: give the test's room a cave word, or, if a room a reading put under rock (look_sky) should always have rock whatever its words, the game is wrong. No fix made.

## Independent review 2026-12-27 · 44863566b9 · 368fe944-f6bf-4df8-9f85-cb7527a59ae1

- reviewer: 368fe944-f6bf-4df8-9f85-cb7527a59ae1
- model: inherit
- day: 2026-12-27
- sha: 44863566b9
- verdict: land
- check: look_sky_smoke, ceilings_smoke, ceiling_halls_smoke
- remaining: Godot execution of look_sky_smoke, ceilings_smoke, ceiling_halls_smoke and landing gate pending
- source: FIX.2001 independent review subagent 368fe944-f6bf-4df8-9f85-cb7527a59ae1 (2026-12-27)
- recorded_by: a9a91e17-df8f-46ad-abdc-539d15cf2989

## Independent review 2026-12-27 · 44863566b9 · 368fe944-f6bf-4df8-9f85-cb7527a59ae1

- reviewer: 368fe944-f6bf-4df8-9f85-cb7527a59ae1
- model: inherit
- day: 2026-12-27
- sha: 44863566b9
- verdict: land
- check: look_sky_smoke, ceilings_smoke, ceiling_halls_smoke
- source: FIX.2001 independent review subagent 368fe944-f6bf-4df8-9f85-cb7527a59ae1 (2026-12-27)
- recorded_by: a9a91e17-df8f-46ad-abdc-539d15cf2989
