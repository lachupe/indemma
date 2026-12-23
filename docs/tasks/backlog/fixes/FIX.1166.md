---
id: "FIX.1166"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "796826e35863 2026-12-16"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_sound_catalogue.py", "test_sound_levels.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "796826e35863 2026-12-16", "topic": {}, "recorded_by": "unregistered"}
implementers: ["session of commit 796826e358, name not recorded"]
closed: "2026-12-23"
---

# FIX.1166 — Sound: Validate sound coverage in installed packs and measure the mix
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

> Ok, continue with FIX.1166 — sound pack coverage, missing recordings, loudness and overall mix balance. Land your work.

Report playable coverage, measure the combined output and run the listening route. ADR 0274 limits music distribution. Coordinate with FEAT.553 ambience and FEAT.564 places. Preserve player settings.

Fact and owner — sound.bed · BedChoice.bed_of and sound.mix · SoundMix.levels.

## Acceptance

- Report direct, fallback, planned, superseded, intentionally silent, dynamic and missing content in the installed packs separately. Validate metadata and import/build provenance. Never freeze map counts.
- Measure and listen on the offline route, including repeated shop loops. Record masking and variation before proposing trim or content changes.

## Validation

tests/audio_command_smoke.gd, tests/sound_mix_smoke.gd, tests/point_sounds_smoke.gd, tests/place_bed_smoke.gd, tests/bed_stingers_smoke.gd, tests/test_sound_catalogue.py, tests/test_readings_sound.py and tests/test_sound_levels.py.

Run `python3 tools/sound_coverage.py --route EMPTY_FOLDER` with both packs installed. Check the report for failed takes and imports. Listen to the stereo Master and compare the individual buses on the [offline route](../../../plan/sound.md#what-to-listen-for).

## Decisions and evidence

15 December 2026 CET · The prior catalogue count treated silent and superseded IDs as content gaps. A skipped file in the level test could hide a partial install. The audit now uses SoundCatalogue.resolve with installed takes and ZoneBook for the dynamic track. The tests cover missing takes, a surviving alternate, fallback and a stale import without depending on room counts.

The [Sound plan](../../../plan/sound.md#what-to-listen-for) records coverage, measurements and replay instructions. All 271 referenced Ogg and 43 zone assets passed. The audit separately lists 26 unreferenced local Ogg files, including retired variants from FEAT.532 (combat and spell recordings). On the offline route music exceeded grass steps by 16 LU and the adjacent smithy by 30.8 LU. The tell arrived 12.3 LU below World in the impact window. Three shop cycles repeated. No defaults, settings or recordings changed. The evidence supports a masking risk. It cannot establish perceived balance.

## Handoff / resume

15 December 2026 CET · Implementation and measurements complete. Local listening copy at `<storage>/ui/sound/FIX.1166-dec15/Listen.wav` alongside the original stereo bus WAVs and report.json. Sound retains listening by ear as a live check, including the recurrent shop transient and the tell during impact. No listening verdict or player acceptance yet. Coordinator agreed on that separation in board reply 3d6827bc5300.

## Independent review

Reviewer: Coordinator 1e1563461e1b, "no implementation contribution", 2026-12-15. Judged SHA: 2cab3ae346. That is older than what landed: the landed commit 796826e358 was made on top of it. Verdict: both corrections verified, listening still open. Original: status board, message e4a0de0d8391, from Coordinator 1e1563461e1b.

## Listening verdict 2026-12-22

The user listened to the route recording of 15 December on the listening page (default volumes). Verdict, in the user's words: "The whole mix was fine". No trim, default or recording change follows from the masking measurements. The sounds added on feat/sound-takes-1222 were not in that recording; their own verdicts are in FEAT.550.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_sound_catalogue.py, test_sound_levels.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered

## Review of the landed state, 2026-12-23

Independent review of origin/main 53801977dd: LAND, nothing against it (storage/sounds-1222/review-d5fb.md). Named check: tests/test_sound_catalogue.py and tests/sound_mix_smoke.gd. sound_mix_smoke green in the landing gate of feat/sound-takes-1222 @ 9753d43f8f (main 624aebc1f3 merged in). Close once that branch is on main.
