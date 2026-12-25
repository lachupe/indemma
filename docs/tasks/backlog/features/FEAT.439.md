---
id: "FEAT.439"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.439 — Freyja zone paintings and area music as a store pack (zones), read by the zone cards and shipped in a release
## Goal and scope

The user, 2026-11-30: put Freyja's zone paintings and the area music, both in MMapper's assets/areas, into the store
as an extra pack, so a release carries them. Until now the Zone card read the paintings from MMapper's build folder
through MUME_AREA_IMAGES (run.sh set it), so a player's install had none.

Owned paths: the store pack `zones` (assets/zones: areas/<key>.jpg and .mp3, LICENSE.JPG.md, LICENSE.MP3.md),
src/runtime/map/zone_book.gd, run.sh, tools/store_check.py PACKS, tools/release/packs.json, data/asset-provenance.json,
tools/meshy/prompt.py and tools/model_writeup.py (their default painting folder).

## Acceptance

- The Zone card shows the painting from res://assets/zones by default, in a checkout and in an exported release;
  MUME_AREA_IMAGES still names another folder.
- A release has a `zones` pack holding the 43 paintings and 43 tracks with both licence files.
- The music is stored, not played: playing it per area is a separate feature.

## Validation

quick_gate (zones_smoke); tools/release/packs.py check; tools/store.sh check.

## Decisions and evidence

- Licences: the music is CC BY-SA 4.0 by Lewis Buckingham (credit him). The paintings are Freyja's (DALL-E 3), for
  "MUME MMapper (non-commercial/fair use or as designated)": shipping them in a public release waits for Freyja's
  OK, which the user asks for (FEAT.6 decision 6). Recorded in data/asset-provenance.json.
- Size: 136 MB (paintings and tracks), pushed to the store as packs/zones (store commit 76d1397d).

## Handoff / resume

Updated: 2026-11-30 CET
Commit: branch feat/zone-pictures-pack
Implemented: the pack, the store record, ZoneBook reading it, run.sh no longer pointing at MMapper
Validation: see the hand-over
Next action: none here; area music playback and Freyja's OK are their own steps
Blockers / unverified: a release start showing a Zone card's painting (not looked at)

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/zone-pictures-pack
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Refresh 2026-12-22

On main since 2026-11-30: the pack is in the store and `ZoneBook` reads it. Open: one start of a released game that shows a zone card's painting. No other work is left here. Freyja's permission for a public release stays its own step, as written above.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
