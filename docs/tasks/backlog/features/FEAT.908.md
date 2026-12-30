---
id: "FEAT.908"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Hardening"
verification: {"scenario": "An effect whose start was seen stands as a row in the lower right with its time on it against the usual time; its tooltip says the community time; a trouble never folds for it"}
topic_plan: "self"
fast_check: "tests/effects_strip_smoke.gd"
deep_check: "tests/hud_lower_right_smoke.gd"
review: {"reviewer": "independent reviewer agent (fresh context)", "model": "opus", "day": "2026-12-30", "sha": "2ae25db0a3fb", "verdict": "land", "check": ["effects_strip_smoke"], "source": "storage/topics/hardening-1230/review-FEAT.908.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
stage: "handed-over"
branch: "feat/effect-timers-1230@2ae25db0a3"
worktree: "mume3d-hs-models"
stage_note: "No bake. Gate passed, review says land, picture seen."
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "Hardening", "machine": "archalpha", "worktree": "mume3d-hs-models", "branch": "feat/effect-timers-1230@2ae25db0a3", "started": "2026-12-30T13:05:59Z"}
---

# FEAT.908 — Effects that last stand as notifications in the lower right corner with a timer ticking up against the expected time
## Goal and scope

Request: the user, 2026-12-30 (words under Decisions and evidence).
Outcome: an effect on the player whose start was seen stands as a row in the lower right column (icon, time on it against its usual time); a trouble's row carries the same time. The icons under the portrait stay.
Constraints: ADR 0184 (community timings are defaults, none for a contested effect), ADR 0191 (troubles' column), ADR 0609 (this change).

## Acceptance

- A spell taken while playing shows a row at the right edge: icon and "2:10 / 26:00", counting up each second; with no known usual time only "2:10".
- Its tooltip has the name, what it is, the community's usual time, the character's own average where measured, how long it is on and about how long is left; it says when an effect can end early or has no usual time.
- An effect only `stat` listed (start not seen) has no row; it stays under the portrait.
- Troubles keep the foot of the column; short of room the good effects give way and no trouble folds for them.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

The user, 2026-12-30: "About the notification bar. For the notifications and things that stick as effect, we probably can add them as
notifications and keep in the right lower corner, with the visible timer ticking up vs expected time. Tooltip - name, more timings
explanations, including community timing values. This, as a ticket i guess for later." Not before the next release.
Now: icons under the portrait with a ring (MAPEDIT.1798 puts "on for" and "about left" in their tooltip). Known times:
data/ui/effect_timings.json (community values) and the learned clocks of src/runtime/session/spell_timers.gd. To settle first: whether
the icons under the portrait stay (the user, 2026-12-29, chose good effects only under the portrait "for now at least").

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

## Independent review 2026-12-30 · 49e9378cdaa7 · independent reviewer agent (fresh context)

- reviewer: independent reviewer agent (fresh context)
- model: opus
- day: 2026-12-30
- sha: 49e9378cdaa7
- verdict: land
- check: effects_strip_smoke
- source: storage/topics/hardening-1230/review-FEAT.908.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Note 2026-12-30

Tests at 49e9378cda: 9 of 9 affected smokes, landing gate passed. The row checks were seen red without the change (43ca02df54); the renewal, own-average and trouble-time checks came later and were not seen red. Open: a look at the picture; many timed rows shorten an open side panel (floor 120 px).

## Independent review 2026-12-30 · 2ae25db0a3fb · independent reviewer agent (fresh context)

- reviewer: independent reviewer agent (fresh context)
- model: opus
- day: 2026-12-30
- sha: 2ae25db0a3fb
- verdict: land
- check: effects_strip_smoke
- source: storage/topics/hardening-1230/review-FEAT.908.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Note 2026-12-30

Picture on f92f26111e (the tip differs only in the sort key and its test): every timed row has its ground, the soonest to end stand nearest the troubles. storage/topics/hardening-1230/effects-corner-2.png. Not looked at: many rows beside an open side panel.
