---
id: "FIX.2532"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-water"
verification: {"visual": "21967 from above shows the same deep blue on Compatibility (web and mobile) as on Forward+, and Forward+ is unchanged"}
topic_plan: "self"
fast_check: "tests/test_shader_colour_space.py"
deep_check: "tests/shader_compile_smoke.gd, and one view of 21967 from above on each renderer"
review: {"reviewer": "water-nobake-reviewer", "model": "claude-opus-5-6", "day": "2027-01-02", "sha": "7122af11ca", "verdict": "land", "check": ["test_shader_colour_space.py"], "source": "independent subagent aac00df5b166413c5, read-only, 2027-01-02", "topic": {}, "recorded_by": "unregistered"}
implementers: ["bugs-water", "e093e5f8-8aca-458c-b34c-d25e6a3335c5"]
stage: "handed-over"
branch: "fix/water-nobake2-0102@7122af11ca"
worktree: "mume3d-bugs-water-0102"
stage_note: "No bake. Review LAND on 7122af11ca. Landing gate ran on 4043abe6fe, the same files (git diff empty): 28 Python modules and 8 of 9 smokes pass, red only in old_kit_smoke (room 101801, known: MAPEDIT.1857, red in other branches too). handover_check refuses for the missing gate record of 7122af11ca alone; arch is held for bake0102 since 13:05."
assignment: {"session": "bugs-water", "name": "bugs-water", "machine": "archalpha", "worktree": "mume3d-bugs-water-0102", "branch": "fix/water-nobake2-0102@7122af11ca", "started": "2027-01-02T12:14:55Z"}
---

# FIX.2532 — The mirror's water at 21967 reflects too dark from above on web and mobile

## Goal and scope

Outcome: the Mirror's still water gives the sky back as brightly on web and mobile as on the desktop; the desktop look stays.
Fact and owner: shader.colour_space, src/shared/world/shaders/colour_space.gdshaderinc

## Acceptance

- Seen from above at 21967 the water on Compatibility (web and mobile) shows the deep blue of Forward+.
- Forward+ and Mobile look exactly as before.

## Validation

test_shader_colour_space.py, shader_compile_smoke.gd; one view of 21967 from above on each renderer.

## Found by the map edit session, 2027-01-02

water_surface_body.gdshaderinc, about line 184; was under MAPEDIT.1822.

## Request and cause 2027-01-02

Capture rooms: 21967 Request: the map edit session's own find while MAPEDIT.1822 was checked. The Mirror's still water must give the sky back as brightly on web and mobile as on the desktop. Cause: web and mobile both run Compatibility (project.godot rendering_method.web and .mobile). There the engine decodes EMISSION from sRGB. still_sky() returned encoded light and fragment() then multiplied it by the share of sky (0.35 from above), so a share of the encoded value was taken, not of the light: about a third of the light is left from above (blue 0.065 instead of 0.215), and nearly all of it at a flat angle, where the share is close to 1. Forward+ and Mobile (the renderer) work in linear and are not touched. Fix: the share is taken first, light_out() in colour_space.gdshaderinc (fact shader.colour_space) encodes the finished light. Guard: tests/test_shader_colour_space.py forbids scaling encoded light in every shader.

## Independent review 2027-01-02 · 7122af11ca · water-nobake-reviewer

- reviewer: water-nobake-reviewer
- model: claude-opus-5-6
- day: 2027-01-02
- sha: 7122af11ca
- verdict: land
- check: test_shader_colour_space.py
- source: independent subagent aac00df5b166413c5, read-only, 2027-01-02
- recorded_by: unregistered
