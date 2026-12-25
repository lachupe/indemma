---
id: "FEAT.302"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.302 — Epic: re-read, re-layout and refresh every instance zone (Moria, the dwarf halls, orc and troll caves, Dol Guldur and the rest)

Type: epic (a map of child tickets; no code under this ID)
Area: instances
Depends on: none to start (step 0 and the pilot); see "Instruments" for what each later step leans on
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16: "We will reread all instance areas, i mean big ones. So, write a big epic ticket to re-read, re-layout,
re-fresh (models, murals, status, lore) all instance zones, including some lesser, but important ones, like OOC, Brolg, dark
tower and of course new ones like dol guldur."

Why: the Blue Mountains survey of 2026-11-15 (FEAT.285; the page "Dwarven Halls of Ered Luin") read all 236 rooms of one
place and found that it reads very differently from what the game builds: levels in another order, a great cavern with
sculpted mountains that is drawn as plain rooms, "outdoor" rooms that are painted halls, half the complex in the wrong wall
dressing. The same is expected of every large place under a roof or under rock. This epic does for each of them what that
survey did for one, and then rebuilds the place from it.

### The zones
Named by the user: Moria; the Blue Mountains halls; the Warrens; the new orc caves (NOC); the troll caves (ABR); and the
lesser but important ones: the old orc caves (OOC), Brolg, the Dark Tower; and new ones such as Dol Guldur.
**Step 0 completes this list from data**: every place the game holds as an instance or local space, with its room count,
region and how it is entered, sorted by size, in one table. The user marks which are in, and the order. Legendhomes and
player houses are out unless the user says otherwise.

### What is done for each zone (one child ticket per step per zone; small zones may take the steps in one)
1. **Re-read.** Every room text of the zone, read across rooms and not one by one (the careful cross-room reading: a hall
   named in six rooms is one hall; a stair "down to the forges" says where the forges are). Output: a survey page in the
   manner of the Blue Mountains one: what the place is, a section with its levels in the order the texts give, a plan per
   level with what each room is, the big spaces as spaces, the ways between levels, the hidden ways, and a list "the text
   says / the game builds today". Every read row is kept, also what nothing draws yet (the user, 2026-11-12: never drop
   data, never drop look words). Readings and the survey go to the knowledge repository; what the game or the bake reads
   stays in Indemma.
2. **Re-layout.** From the survey: levels and their stacking, room sizes and joined rooms for halls and caverns, the great
   spaces as one space, ways up and down where the text puts them, the entrances from the world (each instance entrance
   researched and planted: the user, 2026-11-11, instances are first-class). Layout follows the exits; every change is a
   reversible overlay entry with its reason.
3. **Refresh**, four parts:
   - **Models:** the special things the texts name (statues, thrones, forges, pools, bridges, gates, pillars, the sculpted
     mountains). Look in the models already made first (keep/meshy, about 540 pieces) before asking for a new one; a new
     wish goes through the model process and its request list.
   - **Murals and surfaces:** painted walls and ceilings, carvings, inscriptions, floors of a culture, where the text names
     them.
   - **Status:** what state the place is in and who built it: lived-in, working, abandoned, ruined, flooded, taken over;
     dwarven, orcish, elven, mannish, natural. One dressing across one complex; it changes only where the room texts or the
     room's kind (cave, crevice) say so strongly (the user on the Blue Mountains, 2026-11-15). A strong builder sign gets
     that people's kit everywhere in the place.
   - **Lore:** names of halls and regions on the map and the overview, landmarks inside, what a player should recognise on
     entering; who lives there (mobs by room where known).
4. **Check.** Pictures of the zone against its survey, walked level by level, judged on whole rooms; then the user's
   acceptance per zone.

### Instruments this epic leans on (existing tickets; a zone step waits for the one it needs, not for all)
- The careful cross-room reading design (reading v2) and its prompts in the knowledge repository.
- FEAT.285: the Blue Mountains halls as one place (parked "until the instruments are done"); it becomes this epic's child.
- Special objects: seats, embedding, a special room owning its own sides; models and miniatures.
- FEAT.224 and the entrances work: how an instance is entered from the land.
- FEAT.104, underground part: scale classes (tight, chamber, hall, great) from size words, ceilings and room groups.
- FEAT.293: third person indoors with a cutaway; FEAT.301: the zone overview map (its data is this epic's survey).
- The distance dial (FEAT.294 on) does not apply indoors; great halls are a later discussion (the user, 2026-11-16).

### Order (proposal; the user decides after step 0)
1. Step 0, the table of zones.
2. A **pilot on one small zone** (Brolg or the old orc caves) through all four steps, to fix the method, the survey page's
   form, the cost per room and what the instruments still lack. Write the method down as this epic's `method.md`.
3. The Blue Mountains halls (the survey exists: steps 2-4).
4. The middle ones: the Warrens, the new orc caves, the troll caves, the Dark Tower, Dol Guldur.
5. Moria last: over a thousand joined rooms on one mapper level; its regions and levels must be read out first, and it
   will be split into regions with a child ticket each.

Out of scope: outdoor zones; towns' insides unless the user adds them; MUME facts that only one log shows.

## Acceptance

- Step 0: one table of every instance zone with size, region and entrances; the user's marks and order recorded here.
- Per zone: a survey page the user has read; the "text says / game builds" list closed item by item (built, or parked with
  a reason); no read row lost between the reading and the build.
- Rule: within one complex the wall dressing changes only where the survey names a reason.
- Rule: every way between levels that the text names exists in the layout, and no level stands where the text denies it.
- Rule: every entrance from the world leads into the place where the text says one arrives.
- The pilot's `method.md` exists before the second zone starts.

## Validation

- Per step, in its child ticket. Reading runs are priced before they start (rooms, model, cost) and approved by the user.
- Layout and dressing changes that touch the bake: `tools/preview_bake.sh` with one capture while iterating; the full bake
  is the package's. Pictures are judged on whole rooms, by the worker and then by the verifier.

## Decisions and evidence

- Reference survey: the Blue Mountains page (https://claude.ai/artifact/5FBJ8dauaoGKFic6JqQpvY, private to the user) and
  FEAT.285's record.
- Existing readings by area: `data/world/readings/` (per-area files, `ceilings.json`); the knowledge repository holds the
  prompts, earlier reading runs, scrapes and censuses. Check them before any new run.
- Moria's size (1,128 joined rooms, 55 x 96 cells, one mapper level) is from the scale study of 2026-10-23.
- Open for the user after step 0: which zones are in; the order; whether towns' insides and legendhomes join; a cost
  ceiling per zone for reading runs.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: step 0, the table of instance zones from data (read-only, one small job)
Blockers / unverified: the zone list beyond the ones the user named; what "NOC" and "OOC" cover exactly on the map. ABR is the Ancient Broken Road (the user, 2026-11-23): its caves are FEAT.353

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
