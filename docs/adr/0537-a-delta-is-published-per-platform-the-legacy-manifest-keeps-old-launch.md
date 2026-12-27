# 0537 — A delta is published per platform; the legacy manifest keeps old launchers safe
Status: accepted, revised in part by 0572
Date: 2026-12-23   Decided by: the user (the goal), via the coordinator; the mechanism by the FEAT.740 worker, for review
Tags: release, launcher, distribution, tooling   Tickets: FEAT.740

## Evidence
- 2026-12-23 evening, the user accepted this record: "Yes, go on" (relayed by the coordinator on the board).
- 2026-12-23, the user (relayed by the coordinator): "We need to be able to deploy separately" (per platform), after the
  0.3.1 release was held for every platform because GitHub had no macOS runner for the macOS launcher app job.

## Context
Before this, R2's `delta/` held one `manifest.json`, read by every launcher on every platform and laid over the base by
name; only `engine-<platform>` entries are filtered per platform (`LauncherPlan.is_for`). The packs are shared, so a delta
built for Linux and Windows alone would give macOS players new packs over their old engine and native libraries. No field
of the manifest makes a launcher of 0.3.0 or 0.3.1 skip a delta on one platform, and the launcher's User-Agent
(`indemma-launcher`) names no platform, so the Worker cannot route by platform either.

## Decision
1. **One delta per platform.** R2's `delta/` holds, per platform of the base (`linux.x86_64`, `windows.x86_64`,
   `macos.universal`: the launcher's `LauncherRun.this_platform()`), `manifest-<platform>.json` and its `.sig`: the
   delta that platform installs, cumulative against the base, never a chain. Platforms may stand on different releases.
   Chunk files stay flat and shared (their names carry their sha256).
2. **The new launcher** reads only `manifest-<its platform>.json` (and `.sig`) as its delta; never `manifest.json`. A
   delta manifest names the platforms it serves (`platforms`, signed); a launcher ignores, and says, a delta whose
   `platforms` does not hold its own. A missing per-platform manifest is "no delta" under the existing rules (the serial
   floor keeps an install that took a delta).
3. **The legacy `manifest.json`** stays for launchers from before this ADR (installed 0.3.x, and fresh installs started
   from an older base's launcher download), which lay it over on every platform. It must therefore always be safe on
   every platform: either a delta built for every platform of the base, or a **launcher refresh**: the held platforms'
   current content (the live legacy delta, or the base alone) with only the `launcher` entry replaced by the new build's.
   A legacy launcher that takes it restarts as the new launcher and from then on reads its own platform's manifest.
   `delta.py` refuses a refresh whose launcher is the base's (it would move no launcher) or was exported with another
   Godot than any engine it would run on (`godot` of the entries); `publish.py` refuses a refresh whose release is not
   the one its readers stand on (`launcher_refresh` marks it), so a refresh never changes a player's game.
4. **A partial release** (`delta.py --platforms=linux,windows`) writes the per-platform manifests of the named platforms
   only. `publish.py` refuses it unless, after the publish, the live `manifest.json` was made by this tooling (it carries
   `platforms`); otherwise the release must carry the refresh (`delta.py --refresh-held=<live legacy delta manifest |
   base>`), which writes `manifest.json` and the held platforms' manifests as that refresh.
5. **Rollback protection** is unchanged: one serial counter per build, signed in every manifest; `publish.py` refuses a
   manifest whose serial is below the live one of the same name (or equal with other bytes); a held platform keeps its
   lower serial. The refresh and the partial delta of one build share its serial; they reach disjoint launchers, except a
   legacy launcher that takes the refresh, then the partial delta at the same serial, which the floor allows.
6. **The base is not split.** GitHub's "latest" is one base for every platform: a base release still carries every
   platform's engine. Only deltas are per platform.
7. One publish is one delta folder: chunks first, then every per-platform signature and manifest, `manifest.json` last;
   then the chunks no live manifest (of any name) names are deleted. The 5 GB budget counts the union of every live
   manifest's chunks.
8. The releases Worker serves `manifest-*.json` and its `.sig` short-lived, like `manifest.json`; it is deployed before the
   first per-platform publish.

## Why
The user's goal: one platform's missing build (a CI runner, a broken engine) must not hold the others, and the held
platform must keep working on its version. Launchers already installed cannot change: only what `manifest.json` serves
reaches them, so it carries the transition.

## Consequences
- Revises ADR 0475 point 6 in part: "at most one delta" becomes at most one delta per platform, each against the one base;
  plus the legacy `manifest.json` while launchers from before this ADR exist.
- The first release with this ADR is the transition: its `manifest.json` must be either a full delta for every platform
  or a launcher refresh for the held ones.
- Players on a held platform keep their release; during the transition their launcher updates itself once (a restart), and
  with "Update automatically" off they are offered that refresh under their held release's name.
- During the transition, players on the released platforms whose launcher predates this ADR take the refresh first too:
  with "Update automatically" on, one launcher restart and then the new release in the same start; with it off, they are
  first offered an update named after the release they have, then the new one.
- Open: whether the legacy `manifest.json` can be dropped (once the base on GitHub was made by this tooling and old
  installs are gone).

## Sources
FEAT.740; `tools/release/delta.py`, `tools/release/publish.py`, `src/runtime/launcher/launcher_installer.gd`,
`src/runtime/launcher/launcher_plan.gd`, `services/releases-worker/src/index.js`; docs/manual/releasing.md.
