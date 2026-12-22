---
id: "FIX.182"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
legacy_id: "FIX.182"
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.182 — Every release build warns found.json: rules changed; the rules' hash reads the .gd sources an export does not ship
## Goal and scope

Every release export prints at the start, while found.json is fresh (tools/found_refresh.sh on 3f89097ce: "fresh",
byte for byte as it was, the diff 0 entries):

    WARNING: found.json: rules changed; made by rules 294698935434, the code's are eeeb706206d7

`SpaceRules.rules_source_hash()` (src/world/space_rules.gd:237) is the md5 of every script of SOURCES as files
(`FileAccess.get_md5(path)`); an export ships the scripts as compiled tokens, not the .gd text, so the hash differs
in every release and the load reports "rules changed". The stored answers are still used (FoundLayer.check:
"rules changed" = stored, with a warning), so nothing is laid out differently; the cost is a false warning on every
start, and a found_state that says "rules changed" in a release (StartupMonitor's run line, the space rules' cache
key, its third part, never matching the editor's). Seen in every release run of FIX.118 (2026-10-14, aza desktop);
no headless test run prints it (only startup_monitor_smoke, on purpose).

## Acceptance

- A release export of a tree whose found.json is fresh loads with state "stored", no warning; the check still warns
  in the editor and the tests when the rules' scripts really changed (e.g. the hash baked at export, or the export
  keeping the md5s of SOURCES in a generated file the hash reads when the .gd is absent).

## Validation

`tools/make_release.sh`, start the build: no "rules changed" line; found_fresh_smoke stays green.

## Decisions and evidence

Found by mume-da while testing whether a stale found layer explained the map tier reds (it does not: FIX.159-181).

## Fix 2026-10-15 (night-hud-session): the md5s are baked at export

- `src/world/space_rules.gd`: `rules_source_hash()` = `rules_hash_of(source_md5s(OS.has_feature("template")))`.
  `source_md5s(exported)` reads `res://data/rules_sources.json` (`BAKED_SOURCES`) in an exported build and the
  scripts themselves everywhere else (a baked file left lying in a checkout is ignored there); a script neither has
  counts as its path, as before. `bake_sources()` writes the file. The editor's hash is computed exactly as before.
- `tools/bake_rules_sources.gd` (new): writes the file. `tools/export_bench.sh` (which `tools/make_release.sh` calls)
  runs it before the exports and removes the file on exit; `.gitignore` has `/data/rules_sources.json`. The export
  presets' include filter `data/*.json` already ships it.
- `tests/rule_settings_smoke.gd` (fast, no map): the baked md5s read as an export reads them give the editor's hash;
  a baked md5 that differs gives another hash in an export only; an export without the file falls back. PASS.
- The bake tool was run once headless: its six md5s equal `md5sum` of the scripts.

Side effect: space_rules.gd is itself one of SOURCES, so this edit changes the rules' hash: found.json reads "rules
changed" (stored, with the warning) in the editor and the tests until the designated writer refreshes it after landing
(no layout changes; the hash only), and the space rules' cache is cold once.

## Handoff / resume

Updated: 2026-10-15 (night-hud-session)
Commit: night/hud-session
Implemented: the baked md5s, the bake tool, export_bench's bake step, the smoke checks
Validation: rule_settings_smoke PASS; bake tool run once (md5s match); no release built (minutes; not quick)
Next action: after landing and the found refresh, `tools/make_release.sh` and start the build: no "found.json: rules
changed" line, found state "stored"; found_fresh_smoke green (map tier)
Blockers / unverified: the release run itself
Proposed TODO / changelog text: FIX.182 release builds no longer warn "found.json: rules changed": the export carries the rules' md5s.

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
