---
id: "FEAT.778"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"test": "transcript_key_smoke: Ctrl+L switches between the Log and the transcript only; Full screen transcript decides how it opens"}
topic_plan: "self"
fast_check: "transcript_key_smoke"
deep_check: "transcript_mode_smoke, hud_smoke, menu_smoke"
stage: "handed-over"
branch: "feat/log-two-modes-1225"
worktree: "mume3d-log-two-modes"
assignment: {"session": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-log-two-modes", "branch": "feat/log-two-modes-1225", "started": "2026-12-25T08:56:01Z"}
implementers: ["5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "Small fixes"]
review: {"reviewer": "indemma-reviewer (fresh read-only agent, Opus)", "day": "2026-12-25", "sha": "f70ac65fe791", "verdict": "land", "check": ["transcript_key_smoke", "transcript_mode_smoke"], "source": "storage/small-fixes-1225/review-778.md", "topic": {}, "recorded_by": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7"}
---

# FEAT.778 — Ctrl+L switches between the Log and the transcript; full screen is a setting under the Log's gear
## Goal and scope

Request (the user, 2026-12-25): "Oh, right! The CTRL+L switching between 3 views on log & transcript is very counter-intuituve.
Lets just add full screen transcript in the gear wheel of the Log session.
Ctrl+L should switch only between the two modes - transcript (full or not, selected via gear) and log"
Outcome: two modes, the Log (compact lines over the command row, the world shown) and the transcript. Whether the transcript opens over the left side or over the whole screen is one setting, "Full screen transcript", in the Log & Transcript settings behind the Log's gear.
This replaces the user's words of 2026-12-19 recorded in FEAT.670 and ADR 0430 ("Ctrl+L should switch the transcript, log, full transcript"). The rest of ADR 0430 stands.
Unchanged: what the opened reader and the full screen transcript each look like; Ctrl+M and the other key lists; the terminal login's opened text.

## Acceptance

- A Ctrl+L tap goes from the Log to the transcript and the next one back; holding Ctrl and tapping L again never reaches a third view.
- The Log's gear opens settings with a "Full screen transcript" switch, off as shipped. It decides how the transcript opens, applies at once while the transcript is open, and is kept with the other settings.
- `#mode log|transcript` are the two modes; the Settings entries "Large transcript" and "Transcript mode" are gone, the one switch replaces them.
- Kept settings carry over once: a player who left the view on the opened Log finds the transcript open, not full screen; one who left it in Transcript mode finds it open and full screen.
- A click on the expand button and on the strip's Transcript mark still return to the Log. (Escape never did; the first wording was the assistant's mistake.)

## Validation

- check: transcript_key_smoke
- check: transcript_mode_smoke
- check: key_cycles_smoke
- check: menu_smoke
- check: hud_smoke

## Decisions and evidence

The assistant decided (reversible): the switch ships off, since the opened reader leaves the world in sight.

## Handoff / resume

Next action: a worker builds it on feat/top-strip-1225 (FEAT.775), then an independent review.

## Independent review 2026-12-25 · f70ac65fe791 · indemma-reviewer (fresh read-only agent, Opus)

- reviewer: indemma-reviewer (fresh read-only agent, Opus)
- day: 2026-12-25
- sha: f70ac65fe791
- verdict: land
- check: transcript_key_smoke, transcript_mode_smoke
- source: storage/small-fixes-1225/review-778.md
- recorded_by: 5ecc9e93-87be-5f95-9c96-cd78e101d8e7
