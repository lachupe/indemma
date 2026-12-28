---
id: "FEAT.810"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/emote_picker_smoke.gd: pick inserts at the caret, search and Space select, received *smile* shows as an icon"}
worker_size: "medium"
topic_plan: "self"
fast_check: "tests/emote_picker_smoke.gd"
deep_check: "One independent review; no picture stored in the request"
implementers: ["Compact smiley picker for the command prompt", "Emote picker", "fd3ddaba-3872-4586-8267-97afea3b5bf8"]
landed: "051048a1984f 2026-12-27"
review: {"reviewer": "indemma-reviewer-agent", "model": "claude", "day": "2026-12-27", "sha": "be896f288a95", "verdict": "land", "check": ["emote_picker_smoke"], "source": "reviewer agent's final report to the builder session, 2026-12-27", "topic": {}, "recorded_by": "fd3ddaba-3872-4586-8267-97afea3b5bf8", "landed": "051048a1984f 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.810 — Emote and smiley picker on the command line; received emotes shown as icons
## Goal and scope

Request (user, 2026-12-27): "may be add the most popular smilies in a compact form? Like on chat apps, click there is
a huge selector with icons, sorted in some nice way. Provide this selector from the outside, from the client, possible
to be used in prompt anywhere". Then: "I was talking about emotes. Picking emotes. But well, smiley may also be there.
Result is sent as text. Receiving such text may show emoji for the player. So that it will work on both sides of
indemma." / "Emotes send \"*smile*\" Or in a room, you use emote". Then: "You should be able to type-search in it" /
"And space selects".
Outcome: a button beside the command line opens a picker of socials (grouped as socials.json) and smileys, recently
used first, with type-to-search. A pick goes in at the caret. An emote on an empty line is the social command,
otherwise `*name*`. The transcript and comms drawer draw them as icons; the sent text is unchanged.
Excluded: real emoji characters; a keyboard shortcut; the comms drawer's reply field.
Constraints: ADR 0220 (no addons); docs/current/ui-style.md (no emoji glyphs; the OpenMoji discs are pictures).
Reading "in a room, you use emote" as the social command rather than MUME's `emote` is the session's reading, told to
the user before the build.

Fact and owner: how a transcript line is drawn, `src/runtime/features/console_panel.gd`.

## Acceptance

- A pick is inserted at the caret, replacing a selection; typing filters and Space picks the highlighted entry.
- `*smile*` and `:)` in shown text are drawn as icons, and copying the line still gives the text.
- `*Bob*` and `*an Elf*` are untouched and keep their tell link.

## Validation

emote_picker_smoke

## Decisions and evidence

Branch `claude/feat-emote-picker`.

## Independent review 2026-12-27 · 2c62f00abba8 · indemma-reviewer-agent

- reviewer: indemma-reviewer-agent
- model: claude
- day: 2026-12-27
- sha: 2c62f00abba8
- verdict: land
- check: emote_picker_smoke
- remaining: no test for refresh_live or the wheel over the picker; copied text gains a space before each icon; full-scrollback render time unmeasured
- source: reviewer agent's final report to the builder session, 2026-12-27
- recorded_by: fd3ddaba-3872-4586-8267-97afea3b5bf8

## Independent review 2026-12-27 · 2c62f00abba8 · indemma-reviewer-agent

- reviewer: indemma-reviewer-agent
- model: claude
- day: 2026-12-27
- sha: 2c62f00abba8
- verdict: land
- check: emote_picker_smoke
- source: reviewer agent's final report to the builder session, 2026-12-27; non-blocking notes in the ticket
- recorded_by: fd3ddaba-3872-4586-8267-97afea3b5bf8

## Review 2026-12-27, not blocking

No test covers refresh_live picturing or the wheel over the picker. Copied transcript text gains a space before each icon. Full-scrollback render time is unmeasured.

## Independent review 2026-12-27 · be896f288a95 · indemma-reviewer-agent

- reviewer: indemma-reviewer-agent
- model: claude
- day: 2026-12-27
- sha: be896f288a95
- verdict: land
- check: emote_picker_smoke
- source: reviewer agent's final report to the builder session, 2026-12-27
- recorded_by: fd3ddaba-3872-4586-8267-97afea3b5bf8

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
