---
id: "FEAT.402"
kind: "feature"
status: "done"
priority: "P3"
area: "bake/runtime"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.402 — An exported game starts on a shipped default map
## Goal and scope

The user, 2026-11-29, first: "Why do we need loadmap, really? Map is baked into the game. There should be no
loading." Then, the same hour: "Well, nevermind. Might be ok to load for secrets updates, at least."

So `#loadmap`, `--map=` and reading an MMapper XML at start all stay: loading a newer map, for example one with
secrets, is wanted.

What is left: at start the game reads `~/data/arda.xml` by default, or `--map=` or the `map` setting
(`src/runtime/app/map_explorer.gd:439-476`). The export ships no XML (`export_presets.cfg` include_filter), so an
exported game opens on "Map not found. Type #loadmap to choose a file." It should start on a default map that ships
with the game: the shipped XML itself, or a graph the bake writes. `#loadmap` and `--map=` still pick another one.

## Acceptance

- An exported build starts on the shipped map with no file outside the game.
- `#loadmap FILE` and `--map=FILE` still switch to another map.

## Validation

An export smoke that starts with no `~/data/arda.xml`; quick_gate.

## Decisions and evidence

- The user, 2026-11-29 (above): loading stays. Parked at P3 until a release needs it.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Refresh 2026-12-22

Built on 2026-12-05 by 84ee4e0e44 (ADR 0265, the map is our own text seed): `SHIPPED_MAP` in src/runtime/app/map_explorer.gd is res://data/map, and tools/release/packer.py packs it. Open: one start of an exported game without ~/data/arda.xml, an independent review.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
