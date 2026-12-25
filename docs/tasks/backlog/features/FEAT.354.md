---
id: "FEAT.354"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.354 — Terrain improvements
## Goal and scope

The future list of terrain and location work, named by the user on 2026-11-24 after going over what the new systems cover:
"things to further improve: water, hills, towns & villages, bridges, ruins, icons, special places". This is an umbrella: each
topic gets its own study or tickets when it starts, and existing tickets stay where they are. Nothing here is scheduled yet.

Judged good enough for now by the user (2026-11-24): fields ("a huge facelift"), mountains and roads (may need extra touches),
marshes and swamps. Indoors are "ok" (roofs could use more detail and variation).

### 1. Water (WATER, SHALLOW, UNDERWATER, RAPIDS: 2,523 rooms, 8.4 % of the map)

- One water: river sheets and the land's painted water drawn as one body (FEAT.179); stair-stepped and chequered edges (FIX.372).
- Rivers run on past the mapped rooms instead of ending at a raised bank (FEAT.197, FIX.369).
- Waterfalls the words name but the map lacks or misplaces (FEAT.206, FEAT.227, MAPEDIT.197, 312, 331, 517).
- Wrong water: a dried-up ford drawn as a river (MAPEDIT.548), dry piers and boats on planks (MAPEDIT.237, 328, FEAT.175), a
  character sinking in a room (MAPEDIT.547, 645).
- Coast: Gulf of Lhun and Grey Havens (FIX.69, FIX.260, FEAT.258). Water in instances and underground (FEAT.260, FEAT.262).
- The surface itself: waves, movement, reflection (5.13).

### 2. Hills (HILLS 2,541 rooms, 8.5 %)

Had the big shape pass (FEAT.226). Still to review: how they read up close, and their surface detail. BRUSH (823 rooms, 2.7 %)
has had no review of its own that we know of: look at it in the same pass.

### 3. Towns and villages (CITY 1,042 rooms, 3.5 %, where players spend much of their time)

- Town gates, walls and holes where filler buildings should stand (FEAT.304, FEAT.278, FEAT.201).
- Villages, camps and forts: 49 places (23 + 18 + 8), most with a generic map icon; only the Dunlending Village and the Small
  Encampment have their own model row. Survey: ~/mume/storage/icon-cases-1123/CASES.md (buckets PLACE_VIL, PLACE_CAMP, PLACE_FORT).
  The user decided on five separate village models on 2026-11-22; how many exist is unchecked.

### 4. Bridges, ruins, icons, special places

- Bridges as proper models (PERF.32, FEAT.282).
- Ruins: one ruin kit (FEAT.151, FEAT.241).
- Icons and buildings: FEAT.271, FEAT.297; the rest of the census after the walls wave.
- Special places: roll out by the gem machinery. Big places are built from parts, entrance first
  (docs/current/model-process.md, "Big places: build from parts").

### Raised in the same talk, tracked elsewhere

- Caves, caverns and hewn halls (TUNNEL + CAVERN 3,916 rooms, 13 %): FEAT.212, code on main but not drawn yet; the rollout is pending.
- Forests: Mirkwood and Fangorn feel too dense, and roads and exits are hard to see in first person. Other forests need a check of
  mechanics and gameplay. Live woods are also the largest main-thread cost after PERF.36's first step, so tune them together.
- Not in the user's list, worth a look later: snow and ice edges (FEAT.86, FEAT.173, FIX.583), and life in the world: mobs, birds,
  smoke, weather on the ground (FEAT.139, FEAT.192).

## Acceptance

- Each topic above is either split into its own ticket or study, or closed by the user's look.
- This ticket closes when none of its topics is left open. It claims no fix by itself.

## Validation

Per topic: pictures of the named places, then the user's look. Water surface and motion need a live look: a still cannot judge them.

## Decisions and evidence

- Room counts: map adra-2026-09-20, 29,991 rooms, counted 2026-11-24.
- The water list comes from open ticket titles, not from a fresh look in the game: some may be stale, so recheck before work.

## Handoff / resume

Updated: 2026-11-24 (Europe)
Commit: this ticket
Implemented: nothing; a planning record.
Validation: none needed.
Next action: none until the user picks a topic. The coordinator's proposed order: caves rollout, forests with streaming, water, towns and villages.
Blockers / unverified: the ticket references were read from titles; their current state is not rechecked.

## Refresh 2026-12-22

In the water list FIX.369 (walled river ends) and FIX.372 (stair-stepped water edge) are both done.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
