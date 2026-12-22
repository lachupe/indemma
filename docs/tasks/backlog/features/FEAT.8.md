---
id: "FEAT.8"
kind: "feature"
status: "done"
priority: "P3"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.8"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1089-1107"
closed: "2026-12-12"
---

# FEAT.8 Mobs standing where they are known to live, offline, behind a switch

## Current triage

Offline mobs landed; full-map/performance/toggle follow-ups explicitly left for later by user 2026-10-09.

Evidence: ["TODO.md:1089 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1089–1107

- **FEAT.8 Mobs standing where they are known to live, offline, behind a switch** (F M · U H · I M · C M) *the user,
  2026-10-07*: "Would it be possible to spawn mobs according to that in the offline session as well? Just the models
  in idle or so?", then: "based on option or menu selection". Off unless the user turns it on (an option or a menu
  entry; where it sits and what it is called is the user's to agree, see the no-invented-controls rule), and never
  with a live session: there MUME's own Room.Chars is the only source. What is known today, already read by
  `tools/zone_models.gd` for the zones' model seed: the map's saved room contents (14,242 of 29,991 rooms; 15,560
  lines match a room line of data/mobs/mobs.json), the map's MOB infomarks (39 matched a known name, mostly the
  smobs: Kraken, Witch-King, Mithnaur), and the rooms this client saw a mob in (`sources.seen[].rooms`: 64 mobs, 296
  rooms). Together 611 of 889 mobs have at least one room. Plan: a generated file of room -> mobs from the same
  three sources (the tool shares zone_models.gd's reading); the offline explorer hands a room's mobs to the room
  figures code so each stands in idle with the body play gives it (hand pin, notables, catalogue); a test; a
  capture for the user. Known limits: the contents are a snapshot (a wanderer stands where the mapper met it, a room
  mapped empty stays empty); a mark stands beside its room, so the smobs' rooms are checked by hand; about 280 mobs
  have no known room; some smobs still draw a stand-in. Questions for the user: the switch's place and name; only
  smobs and named mobs, or every known mob; one of each line or as many as the room's contents list.
  **Landed 2026-10-09** (Game > Mobs where they belong, `--theory-mobs`; 0b1c955a). Follow-ups, **left for later by
  the user (2026-10-09)**: a full-map check of where they stand (headless), frame times with the layer on (needs
  rendering, the user's yes), the switch while a character is logged in.

## The user's verdict (2026-12-12)

> "close, done"

Closed as done.
