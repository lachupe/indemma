---
id: "FEAT.740"
kind: "feature"
status: "done"
priority: "P0"
area: "feature"
renamed_from: []
owner: "unassigned"
worker_size: "large"
topic_plan: "self"
verification: {"scenario": "delta, publish and worker tests and the launcher smokes pass: a partial delta writes only the named platforms' manifests, publish refuses a partial release without a per-platform-aware manifest.json, the launcher reads manifest-<platform>.json and ignores a delta not for its platform", "judgement": "Design reviewed: a release for some platforms leaves the others on their installed version, still working"}
fast_check: "tests/test_release_delta.py tests/test_release_publish.py tests/test_releases_worker.py"
deep_check: "tests/launcher_install_smoke.gd tests/launcher_run_smoke.gd"
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac", "FEAT.740 worker (Opus)"]
landed: "11454f548ffe 2026-12-24"
landed_work: "11454f548ffe"
review: {"reviewer": "fresh indemma-reviewer-large subagent", "model": "sonnet", "day": "2026-12-23", "sha": "11454f548f", "verdict": "land", "check": ["test_release_delta.py", "test_release_publish.py", "test_releases_worker.py", "launcher_install_smoke"], "remaining": "ADR 0537 is proposed: the user accepts the one-time launcher refresh and the two-step transition update; F5b: Worker cache checked at read-back, after the switch; deploy the releases Worker before the first per-platform publish", "source": "storage/feat740/review.md", "topic": {}, "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "landed": "11454f548ffe 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.740 — Publish a release per platform: some platforms update while the others stay on their version and keep working
## Goal and scope

Request: the user, 2026-12-23 (relayed by the coordinator): "We need to be able to deploy separately" and "Start a worker
on it"; later the same day: "Let opus refine and deepseek implement". Facts of the day are in the last section.
Outcome: a delta can be published for some platforms while the others stay on their installed release and keep working,
safe for launchers already installed (0.3.0, 0.3.1). Design: ADR 0537. Excluded: a base for some platforms (GitHub
"latest" is one base for all); deploying the Worker; any publish, promote, tag or R2/GitHub change (dry runs only).
Depends on: none.
Constraints: ADR 0475 (point 6 revised in part by ADR 0537), ADR 0468 (signed, never backwards), ADR 0474 (only the
engine is per platform), ADR 0221.

Fact and owner: release delta layout: tools/release/delta.py writes it, tools/release/publish.py publishes it, the
launcher (src/runtime/launcher/launcher_installer.gd) reads it.

## Acceptance

- `delta.py --platforms=linux,windows` over a base of three platforms writes `manifest-linux.x86_64.json` and
  `manifest-windows.x86_64.json` (identical signed bytes, `platforms` naming both), no `manifest.json`, and refuses a
  named platform whose engine the new build lacks; a non-engine pack dropped is still refused.
- `delta.py` for every platform (the default) writes `manifest.json` and every `manifest-<platform>.json`, identical bytes.
- `delta.py --platforms=.. --refresh-held=PATH|base` also writes `manifest.json` and each held platform's manifest as the
  launcher refresh: the held content's entries with only `launcher` replaced by the new build's, the held content's
  release name and notes, the new serial, `platforms` = every platform of the base.
- `publish.py` publishes every manifest of the folder (chunks, then per-platform sig+manifest, `manifest.json` last);
  refuses a serial below the live one of the same name (or equal with other bytes); refuses a partial release when the
  live `manifest.json` afterwards carries no `platforms`; deletes only chunks no live manifest names; budget on the union.
- The launcher reads `manifest-<its platform>.json` (+ `.sig`) as its delta and ignores (with a note) a delta whose
  `platforms` lacks its platform; the Worker serves `manifest-*.json(.sig)` short-lived.
- Compatibility: a launcher of 0.3.x reading `manifest.json` after a partial publish with refresh gets only the new
  launcher on a held platform (its game unchanged) and, after its restart, its own platform's delta.

## Validation

Python: tests/test_release_delta.py, tests/test_release_publish.py, tests/test_releases_worker.py (and
services/releases-worker/test/worker.test.js). Godot smokes (one slot run): tests/launcher_install_smoke.gd,
tests/launcher_run_smoke.gd. No bake, no picture.

## Decisions and evidence

Design: ADR 0537 (proposed; written by the FEAT.740 worker, 2026-12-23). Key facts read in code: the launcher's
User-Agent is the constant `indemma-launcher` (launcher_http_source.gd), so the Worker cannot tell platforms of installed
launchers apart; LauncherPlan.is_for filters only engines; the launcher pack (launcher.pck) is platform-free and loads no
native library (export preset "Launcher"), so a new launcher.pck runs on a 0.3.0 engine.
Rejected: (a) routing by User-Agent (installed launchers send none with a platform); (b) a "poison" engine entry for the
held platform without sums (0.3.0 launchers there fail the plan and show an error with Offline start on every start: the
game keeps working but the player sees a failure; a hack).
Questions for the user (reported by the worker): the transition release must ship a launcher refresh (or wait for a full
macOS build); macOS players then see their launcher update once and, with automatic updates off, an offer named after
their held release.

### Implementation spec (for the implementer)

Platform strings are the launcher's: `linux.x86_64`, `windows.x86_64`, `macos.universal`; an engine entry is
`engine-<platform>`. Short names on the command line (`linux`, `windows`, `macos`) map to the base's platform whose string
starts with `<short>.`; a full string is accepted too.

delta.py
- `platforms_of(manifest)`: sorted platforms from its `engine-*` entries.
- `plan(base, new, expect_base, platforms=None)`: platforms None = every base platform. Refuse a named platform not in the
  base, or whose engine the new build lacks. An engine of the base whose platform is not named: not a "drop"; leave it
  (and any new-build engine of an unnamed platform) out of the delta. Non-engine drops stay refused. The manifest gains
  `platforms` (named, sorted) and `base_platforms` (the base's, sorted).
- `refresh(base, held, new, serial)`: held = a delta manifest dict or None (base alone). Entries = held's packs (or []) with
  the `launcher` entry replaced by the new build's when its version differs from the base's (removed when equal to the
  base's); release/notes = held's (or the base's); kind delta, base = base release, serial = new serial, `platforms` =
  `base_platforms` = every base platform. Refuse a held delta for another base.
- `make(..., platforms=None, refresh_held=None)`: writes `manifest-<p>.json` for each named platform; when every base
  platform is named also `manifest.json` (same bytes); with `refresh_held` (a path or "base"), refused when every platform
  is named, writes `manifest.json` and `manifest-<held p>.json` as the refresh. Each written manifest signed (identical
  bytes may copy the signature). Chunks: every chunk any written manifest names (the refresh's held chunks come from
  `--held-chunks DIR`, required when the held delta names chunks; the launcher's chunks from --chunks). upload.txt lists
  them all; a new `manifests.txt` lists the manifest names written.
- CLI: `--platforms`, `--refresh-held`, `--held-chunks`.

publish.py
- Reads `manifests.txt` (refuse without it). check_local verifies each listed manifest (signature, kind delta, chunks).
- Live names = `manifest.json` + `manifest-<p>.json` for p in the union of every local manifest's `base_platforms` and
  `platforms`. Read each live one (None when absent).
- Refuse: a local manifest whose serial is below the live one of its name, or equal with other bytes.
- Refuse a folder without `manifest.json` when the live `manifest.json` is absent or has no `platforms`.
- uploads = chunks of local manifests not named by any live manifest; deletes = (chunks of live manifests that are being
  replaced, and journal leftovers) minus chunks of every live-after manifest. Budget: union of live-after chunks.
- Order: chunks; then each `manifest-*.json` (sig first, manifest second); `manifest.json` (sig, manifest) last; deletes;
  read back every written name (bucket and --url).

Launcher
- LauncherPlan: `static func delta_manifest(platform: String) -> String` = "manifest-%s.json" % platform. Installer reads
  the delta with that name and its signature `<name>.sig` (`_signature_problem` takes the manifest name).
- ReleaseManifest parses `platforms: PackedStringArray` (a list of strings; anything else is a problem).
- LauncherPlan.make: a delta whose `platforms` is non-empty and lacks `platform` is ignored with a note.

Worker: SHORT_LIVED becomes a test: `manifest.json`, `manifest-<name>.json` and their `.sig`.
update.sh: `--platforms` and `--refresh-held` passed through to delta.py. Docs: docs/manual/releasing.md and skill
indemma-release name per-platform deltas, the refresh and the transition.

## Goal, user's words and today's facts

The user, 2026-12-23, about 18:30 (relayed by the coordinator): "We need to be able to deploy separately" (per platform). Goal: publish a release (delta or base) for some platforms while the others stay on their installed version and keep working. Today's facts (2026-12-23, release 0.3.1, base v0.3.0): a) The 0.3.1 release was blocked for all platforms because GitHub had no macOS runner (macos-15 capacity): the CI job "macOS launcher app" of run 51359011905 (tag v0.3.1) failed 5+ times with "The job was not acquired by Runner of type hosted even after multiple attempts". Linux and Windows were ready but could not be published alone. b) Installed 0.3.0 launchers apply any delta on every platform: src/runtime/launcher/launcher_plan.gd lays the delta's entries over the base by name for all platforms; only engine entries ("engine-<platform>") are filtered per platform (is_for()). No manifest field lets a launcher skip a delta on one platform. c) So a Linux+Windows-only delta would give macOS players the new packs over their old engine and native libraries (native libraries changed between 0.3.0 and 0.3.1), a likely broken game. d) tools/release/delta.py refuses a new release that lacks a pack the base has ("the base has it, the new release drops it"), so a build without engine-macos is refused. e) The macOS launcher app zip (indemma-launcher-macos.zip) is only the fresh-install download on the base release; it is not in the delta (build.sh keeps it out of the manifest). build.sh already has --launcher-app=FILE. Design constraint: it must be safe for launchers already installed (0.3.0 and 0.3.1 behaviour cannot be changed retroactively), e.g. per-platform delta manifests or a platform list the current launcher already honours, plus rollback protection (signed serial) kept intact. No implementation now; design first.

## Independent review 2026-12-23 · 31d7ef5ea3 · fresh indemma-reviewer-large subagent

- reviewer: fresh indemma-reviewer-large subagent
- model: sonnet
- day: 2026-12-23
- sha: 31d7ef5ea3
- verdict: land
- check: test_release_delta.py, test_release_publish.py, test_releases_worker.py, launcher_install_smoke
- remaining: ADR 0537 is proposed: the user accepts the one-time launcher refresh and the two-step transition update; F5b: Worker cache checked at read-back, after the switch; deploy the releases Worker before the first per-platform publish
- source: storage/feat740/review.md
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac

## Independent review 2026-12-23 · 11454f548f · fresh indemma-reviewer-large subagent

- reviewer: fresh indemma-reviewer-large subagent
- model: sonnet
- day: 2026-12-23
- sha: 11454f548f
- verdict: land
- check: test_release_delta.py, test_release_publish.py, test_releases_worker.py, launcher_install_smoke
- remaining: ADR 0537 is proposed: the user accepts the one-time launcher refresh and the two-step transition update; F5b: Worker cache checked at read-back, after the switch; deploy the releases Worker before the first per-platform publish
- source: storage/feat740/review.md
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
