---
id: "FEAT.873"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "01a2ba4d-b192-75e2-bff2-b749acf4a276"
verification: {"visual": "Ruby seams rise on the piers and the upper stone face has depth"}
topic_plan: "self"
fast_check: "dwarven_hall_smoke"
deep_check: "ceilings_smoke"
review: {"reviewer": "codex-inlay-review", "model": "Codex high", "day": "2026-12-28", "sha": "fe75aca9302d", "verdict": "land", "check": ["dwarven_hall_smoke", "ceilings_smoke"], "source": "storage/ered1228/inlay-review.md. Ruby facets and upper rock skirt checked.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276"}
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
stage: "baking"
branch: "feat/dwarf-inlay-1228"
worktree: "mume3d-dwarf-sites-1228"
stage_note: "package nb7"
assignment: {"session": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "name": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "machine": "archalpha", "worktree": "mume3d-dwarf-sites-1228", "branch": "feat/dwarf-inlay-1228", "started": "2026-12-28T15:37:44Z"}
---

# FEAT.873 — Inlay the Hall of Rubies and facet tall natural walls in the Blue Mountains
## Goal and scope

The user on December 28 said “ruby piers or this ruby thigs on the walls look like fire alarms” and asked “Also some of the caverns look like old cavern wall kit, am I right?” Draw on the requested image studies. Preserve Moria and the natural versus worked distinction under ADRs 0186 and 0456.

## Acceptance

- Room 31 has slender bronze-bordered ruby seams in place of square red studs.
- Tall stone walls of Felak Mahal have relief up to the vault while leaving paths and entrances clear.

## Validation

Capture rooms: 31, 22

Run dwarven_hall_smoke for the inlay depth, cavern mesh and cache. Inspect the ceiling and the ruby wall at eye level.

## Decisions and evidence

Use the branching garnet and rough folded stone in storage/ered1228/studies/ruby.png and mahal.png. The temple statues remain as read. No changes to the city layout.

## Handoff / resume

Verify these views together with the burial room pass.

## Independent review 2026-12-28 · fe75aca9302d · codex-inlay-review

- reviewer: codex-inlay-review
- model: Codex high
- day: 2026-12-28
- sha: fe75aca9302d
- verdict: land
- check: dwarven_hall_smoke, ceilings_smoke
- source: storage/ered1228/inlay-review.md. Ruby facets and upper rock skirt checked.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276
