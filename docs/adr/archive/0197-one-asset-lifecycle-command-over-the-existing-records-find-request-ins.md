# 0197 — One asset lifecycle command over the existing records: find, request, install, add, reserve, retire, release
Status: superseded by 0457
Date: 2026-11-30   Decided by: the user (the lifecycle); the one command over the existing records by the Asset reshaping
session, following the user's 2026-11-28 answers (the request list stays the one wish list; no second list)
Tags: store, release, tooling, models   Tickets: FEAT.440

## The user's words
2026-11-30, to the Laptop Coordinator: "we need to finish the asset reshaping, to be able to allocate, create, generate,
find, install, retire, and actually find out what is in the release for assets."
2026-11-30, later: "Make sure we have a request, reservation and retiring options for assets. Right now troll kits
should be reserved for the warrens reshaping."
2026-11-28 (asset management review): the request list `docs/model-requests.md` stays, the one wish list, and "must be part
of" the model skills; the "built, not used" list becomes an automated asset list.

## Context
Finding whether a model exists meant reading five lists (pieces, things, the request list, the store, `keep/meshy`). An
installed model reached the game whether or not anyone said it was for use, and nothing said what a release holds or under
which licences. ADR 0196 gave the release set (`data/release/`); it needs a way in and a way out.

## Decision
`tools/assets.py` is the one command for an asset's life, over the records that exist; it keeps no list of its own:
- **find WORDS**: installed pieces (released or library only), the library's files, thing records, request rows and Meshy
  jobs in `keep/`. Reuse first.
- **request THING --for=PLACE --ticket=TICKET**: find first (the thing id's words); with no match (or `--anyway`) it
  writes the one row, status `requested`, in `docs/model-requests.md` (skill mume3d-request-model); never a second row for
  a thing.
- **create, generate**: unchanged (`tools/meshy/meshy.py`, `tools/tripo/tripo.py`, the picture batches), into `keep/` and
  `data/things/`.
- **install CATALOGUE**: `tools/meshy_kit/install.py` (pack, piece, provenance), then each item that names a use (a
  `target` other than `{"none": ...}`, or a place in `assign`) goes into the release set; a `none` item stays in the
  library only.
- **add PATH** checks a library file out into the release set; **retire PATH** takes one out (it stays in the library and
  `keep/`), refused while the census finds it used or it is reserved.
- **reserve PATH|FOLDER --for=PURPOSE** keeps files in the release for a named use not yet drawn (a ticket, a reshaping):
  the release-set line carries `# reserved: PURPOSE`, so the reservation lives in the same list; the census check no longer
  offers them as retire candidates. **unreserve** drops the mark, **reserved** lists them by purpose. The first: the troll
  kit (`assets/wallkits/troll`) for the warrens reshaping, FEAT.242 (the user, 2026-11-30).
- **release**: what the release holds, per pack against the library, by licence, and every file whose licence forbids
  redistributing it (`redistribution_allowed: false` in `data/asset-provenance.json`: shipped only inside our packs).

## Why
One place to ask "do we have it, is it shipped, may we ship it", and one way into and out of the release, so a release is
what someone decided and the gate (ADR 0196) checks.

## Consequences
- The model skills call `tools/assets.py find` before a request and `tools/assets.py install` for a kit; other installers
  (`tools/images/tripo_install.py`, `tools/player_bodies.py`) are followed by `tools/assets.py add`, or the gate's
  `tools/asset_census.py check --add-missing` once a code path uses the file.
- `release` shows that much of the release has no provenance row of its own (texture tiers, creature bodies): those rows are
  a follow-up before the repository goes public.
- Refines ADR 0193 point 1 (moving an asset between the stores is a step of one command).

## Sources
FEAT.440; ADR 0193, ADR 0196; docs/current/asset-stores.md; docs/tasks/review/asset-management-2026-11-28.md (the user's
answers); tools/assets.py, tests/test_assets_tool.py.
