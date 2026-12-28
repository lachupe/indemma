---
id: "FIX.1703"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "0941843c8a7f 2026-12-25"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "8b0f1a9b4f2c", "verdict": "land", "check": ["native_bands_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-1703.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "0941843c8a7f 2026-12-25"}
implementers: ["Bugfixing"]
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1703 — Dead band code: RoomBands.build_band and the BandSite jobs only it creates
## Goal and scope

Outcome: `RoomBands.build_band` and the BandSite jobs are gone; the bake draws the sides.

## Acceptance

- No code creates or reads a BandSite; the client compiles and draws as before.

## Validation

architecture_smoke, scripts_compile_smoke, reach_preload_smoke.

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

## Finding 2026-12-25

Found by the independent review of FIX.1497, not asked for by the user. RoomBands.build_band (src/runtime/rooms/room_bands.gd) has had no caller since 06760f44c0, which removed the last one in room_borders.gd. The BandSite jobs (room_bands.gd:100) are created only there. Check the native twin (band_body) for a remaining reader first.

## Independent review 2026-12-25 · 8b0f1a9b4f2c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 8b0f1a9b4f2c
- verdict: land
- check: native_bands_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1703.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
