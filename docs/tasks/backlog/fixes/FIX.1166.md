---
id: "FIX.1166"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1166 — Sound: Validate sound coverage in installed packs and measure the mix
## Goal and scope

User, 15 December 2026, [Sound review and original request](../../../plan/sound.md)

> And then start fixing & implementing

Report playable coverage, measure the combined output and run the listening route. ADR 0274 limits music distribution. Coordinate with FEAT.553 ambience and FEAT.564 places. Preserve player settings.

Fact and owner — sound.bed · BedChoice.bed_of and sound.mix · SoundMix.levels.

## Acceptance

- Report direct, fallback, planned, superseded, intentionally silent, dynamic and missing content in the installed packs separately. Validate metadata and import/build provenance. Never freeze map counts.
- Measure and listen on the offline route, including repeated shop loops. Record masking and variation before proposing trim or content changes.

## Validation

tests/sound_mix_smoke.gd, tests/point_sounds_smoke.gd, test_sound_catalogue.py, test_readings_sound.py, test_sound_levels.py and the listening route in the plan.

## Decisions and evidence

Local files resolve for explicit events but planned, dynamic and silent IDs inflate coverage. The median music versus base estimate is 14.6 dB. The combined mix remains unmeasured.

## Handoff / resume

15 December 2026 CET · Reviewed on the audio paths shared with `1077bc3bf4`.
Open for implementation. Next action for Sound is to reproduce the acceptance cases above in the named checks.
