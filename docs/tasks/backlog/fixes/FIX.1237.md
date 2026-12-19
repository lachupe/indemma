---
id: "FIX.1237"
kind: "fix"
status: "parked"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "numbers in the acceptance read back from the laptop log"}
topic_plan: "self"
fast_check: "unit test named in Validation"
deep_check: "laptop run read back with the commit"
---

# FIX.1237 — Four Quaternius _Arms outfits have no import on the laptop and fall back to stand-in shapes
## Goal and scope

Request: Found in the laptop run of 2026-12-17: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, vulkan/mobile, render scale 0.7, BALANCED power mode; the laptop crashes in performance mode, so balanced is the standing condition, not a ticket). Four Quaternius outfits fail to load, "no imported .scn on the laptop": Female/Male _Peasant_Arms and _Ranger_Arms .gltf; stand-in shapes stay.
The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
Outcome: Female and Male Peasant_Arms and Ranger_Arms outfits load on the laptop as on arch: either the laptop import covers them or the shipped release carries them imported. Excluded: other outfits.
Depends on: Related: ADR 0404 (the shipped body list), FEAT.113 and FEAT.399 (Quaternius assets).
Constraints: ADR 0019 (find why the import is missing on the laptop; do not copy .scn by hand).

Fact and owner: none

## Acceptance

- A laptop start logs no load failure for the four _Arms outfits, and a character wearing each shows the outfit rather than a stand-in shape (picture or log row per outfit).
- A check lists every outfit gltf and its import on the laptop and on arch: zero missing.
- Failure case: the four removed from the list, or the failure line muted, does not count.

## Validation

Fast: the asset import check for the four files. Deep: a laptop start log. Regression: arch outfit load unchanged.

## Decisions and evidence

Seen 2026-12-17 in the laptop log (four errors). Cause to find: Godot import not run on the laptop for these files, or the files missing from the store pull or the import list.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: records/laptop-run-1217
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: none (record only)
Validation: none yet
Next action: On the laptop check the four files and their .import entries; find why import skipped them.
Blockers / unverified: none

## Parked 2026-12-19 (worker fix-1225-1237-1230-models)

Asked the Tripo player model regeneration session (FEAT.661) whether these outfits survive (board message 50e279430c21). Its reply
(d6f86b3826b5): FEAT.661 remakes only the player bodies of assets/ui/avatars/index.json; the four Quaternius _Arms outfits are not player
bodies, and nothing in data/, src/, data/release/ or the avatar index names them (git grep 2026-12-19, rechecked here: no hit for
Peasant_Arms or Ranger_Arms in data, src, tools or bake; the files are not in the laptop's assets either). The user wants all low-poly
models removed (2026-12-19, FEAT.662 "We got to remove all lowpoly models"). Fixing their laptop import would be spent on files about to
leave. Parked under FEAT.662: when FEAT.662 retires the Quaternius outfits (or FEAT.399 drops them), close this as superseded; if any of
the four is kept, reopen and find why the laptop import skips it.
