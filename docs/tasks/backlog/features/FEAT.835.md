---
id: "FEAT.835"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Releases on GitHub and IPv4 fallback"
verification: {"test": "test_release_publish.py passes: chunks, signature and manifest reach the GitHub delta release, a broken upload leaves the old pair"}
topic_plan: "self"
fast_check: "test_release_publish.py, test_release_delta.py"
deep_check: "launcher_install_smoke, launcher_run_smoke"
review: {"reviewer": "Opus review agent", "model": "opus", "day": "2026-12-27", "sha": "3f4ac74da42b", "verdict": "land", "check": ["test_release_publish.py"], "source": "2026-12-27: merge with main checked, land", "topic": {}, "recorded_by": "acf3796b-e228-469c-b4e6-78fcaff99d1f"}
implementers: ["GitHub releases", "GitHub releases session", "Releases on GitHub and IPv4 fallback", "acf3796b-e228-469c-b4e6-78fcaff99d1f"]
stage: "handed-over"
branch: "feat/835-github-releases@3f4ac74da4"
worktree: "mume3d-feat835"
stage_note: "gate passed 19:40"
assignment: {"session": "acf3796b-e228-469c-b4e6-78fcaff99d1f", "name": "Releases on GitHub and IPv4 fallback", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-feat835", "branch": "feat/835-github-releases@3f4ac74da4", "started": "2026-12-27T18:03:06Z"}
---

# FEAT.835 — Releases and future deltas live fully on GitHub, not on Cloudflare R2
## Goal and scope

Request: the user, 2026-12-27 (quoted under "Decision").
Outcome: the base and every later delta are read from GitHub; installed launchers move over with the next base. Not: finds and map-edit uploads, taking the releases Worker or R2 down, publishing anything.
Constraints: ADR 0572 (revises 0475 and 0537 in part), ADR 0207, ADR 0221.

## Acceptance

- `publish.py` writes the delta to the `delta` pre-release on GitHub; a broken upload leaves the published signature and manifest.
- A new launcher's delta address is GitHub; an old `launcher.cfg` naming a workers.dev delta is read as GitHub's.
- A new base installs while the old delta still answers.

## Validation

Fast: `test_release_publish.py`, `test_release_delta.py`, `test_release_launcher_app.py`. Deeper: `launcher_install_smoke` (`moves_from_the_old_delta_to_a_new_base`, `moves_the_delta_address`), `launcher_run_smoke`. Not run: a real `gh` upload, a shipped 0.4.3 launcher against a new base.

## Decisions and evidence

ADR 0572. The first release after landing must be a full base for every platform.

## Handoff / resume

Updated: 2026-12-27
Implemented: GitHub publisher, delta without the R2 budget, old-address mapping in `launcher_config.gd`, docs.
Next action: land, then release the base (steps: docs/manual/releasing.md, "The switch from R2 to GitHub").
Blockers / unverified: real GitHub replace-and-rename behaviour until the first `publish.py --apply`.

## Decision, 2026-12-27

The user: "And yes, use github fully for release and future deltas", answering whether the next release can switch to GitHub fully. Changes ADR 0475 points 6, 8 and 10 and the R2 publishing of ADR 0537; needs a new ADR. Finds and map-edit uploads stay on Cloudflare. Installed launchers name the R2 delta address in launcher.cfg, so the change needs a way over for them. Publishing a release stays on the user's word.

## Independent review 2026-12-27 · d445585b7daa · Opus review agent

- reviewer: Opus review agent
- model: opus
- day: 2026-12-27
- sha: d445585b7daa
- verdict: land
- check: test_release_publish.py
- source: 2026-12-27 review of feat/835-github-releases: rename flow failed at each write and rerun cleanly; land if the gate and smokes pass
- recorded_by: acf3796b-e228-469c-b4e6-78fcaff99d1f

## Independent review 2026-12-27 · 786eeb8181ce · Opus review agent

- reviewer: Opus review agent
- model: opus
- day: 2026-12-27
- sha: 786eeb8181ce
- verdict: land
- check: test_release_publish.py
- source: 2026-12-27: lint only since d445585b7d, land
- recorded_by: acf3796b-e228-469c-b4e6-78fcaff99d1f

## Independent review 2026-12-27 · 3f4ac74da42b · Opus review agent

- reviewer: Opus review agent
- model: opus
- day: 2026-12-27
- sha: 3f4ac74da42b
- verdict: land
- check: test_release_publish.py
- source: 2026-12-27: merge with main checked, land
- recorded_by: acf3796b-e228-469c-b4e6-78fcaff99d1f

## Release bar, 2026-12-27

User: 0.5.0 is held until all unfixed Hardening bugs are fixed ('All bugs: hold for the 37 unfixed bugs; 16 feature requests can wait'). Non-bake landings continue.
