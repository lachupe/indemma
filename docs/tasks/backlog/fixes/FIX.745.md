---
id: "FIX.745"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "650a251ec35f 2026-12-17"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "independent reviewer (not named)", "day": "2026-12-17", "sha": "650a251ec3", "verdict": "land", "check": ["test_meshy_finish_defaults.py"], "source": "<storage>/ticket-analysis-1216/oldbugs-13-14-review.md; the SHA from the hand-over, board message 5ab58c683aaa", "landed": "650a251ec35f 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.745 — tools/blender/meshy_finish.py defaults to flat shading and 256 px textures; the house rule is smooth at 1024 px (tools/meshy/family.json)
## Goal and scope

`tools/blender/meshy_finish.py` defaults to `--texture 256` and flat faces (its `--smooth` is opt-in, lines 31-32), the
dropped Standout 7 look. The user's standing rule: bodies and models are finished smooth at 1024 px, as every `finish`
command in `tools/meshy/family.json` already passes (`--smooth --texture 1024`). A run that forgets the flags makes a flat,
blurred model. Owned path: tools/blender/meshy_finish.py (and its docstring), plus any caller that relies on the old
default.

## Acceptance

- Without flags, meshy_finish.py keeps smooth normals and caps textures at 1024 px; flat or smaller textures only by an
  explicit flag.
- The docstring no longer describes the Standout 7 look as the target.

## Validation

A unit test of the argument defaults; the plain quick gate.

Named checks: a new test: test_meshy_finish_defaults.py (to be written by the fix: meshy_finish.py without flags keeps smooth normals and a 1024 px texture cap).

## Decisions and evidence

- Found by the pre-public audit's skill review, 2026-11-30; filed by the Asset reshaping session on the Laptop
  Coordinator's word. The rule is in skill indemma-fix-models (branch docs/rules-from-memory).

## Handoff / resume

Updated: 2026-12-17 CET
Commit: branch fix/FIX.745-finish-defaults-1217
Implemented: meshy_finish.py defaults to `--texture 1024` and smooth normals (`--smooth` is now on by default; flat faces
only with `--no-smooth`); its docstring names the house finish, not the Standout 7 look. The family.json classes that
passed no flags (small props, weapons, items) now get the house finish too, as the user's 2026-10-22 rule says ("never the
old flat, 256 px Standout 7 look"); callers that pass `--smooth --texture N` parse as before. Skill indemma-fix-models and
docs/current/assets-and-models.md updated. Existing models are not refinished.
Validation: tests/test_meshy_finish_defaults.py (bare run smooth at 1024; flat and smaller only by flag); quick gate.
Next action: land; no bake (a tool's defaults only; nothing the game or bake reads changes).
Blockers / unverified: no Blender run of the changed tool (the parser is the change; the finish code paths are unchanged).

## Retake 2026-12-19

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the words concern only tools/blender/meshy_finish.py's default flags (smooth, 1024 px); '1024' was read as a room id, and room 1024 (a grassy field with dry-stone walls in all four pictures) has nothing to do with it. No in-game picture can show a tool default.
Missing view: none in the game: needs a non-picture check (a bare meshy_finish.py run's output) or removal from the picture queue

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. The source names no SHA. Verdict: LAND. Original: <storage>/ticket-analysis-1216/oldbugs-13-14-review.md.

## Independent review 2026-12-17 · 650a251ec3 · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- day: 2026-12-17
- sha: 650a251ec3
- verdict: land
- check: test_meshy_finish_defaults.py
- source: <storage>/ticket-analysis-1216/oldbugs-13-14-review.md; the SHA from the hand-over, board message 5ab58c683aaa
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
