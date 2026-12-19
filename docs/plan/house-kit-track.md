---
status: current
checked: 2026-12-18
---
# House kit track: Bree's streets from the rooms' words

Goal 9 in [the goals](goals.md). The user opened this track on 2026-12-18: "Make it new it's own track. Move all
belonging tickets to it. Link and reference the studies." The goal it serves, from the same day: "Keep working, you
final great goal is to have a prototype of bree streets in the POC". Also: "continue work on getting the kit ready, get
the bree look first."

The POC is the house lab (`tools/house_lab/`, ticket [FEAT.633](../tasks/backlog/features/FEAT.633.md)). Its procedural
houses are built from fixtures by rule: every choice is offered only where it fits, drawn once, and guarded by a check
that cannot be reached. The Pony block in the game comes after the lab prototype.

## Start here

- **The handover:** [FEAT.633, "Topic handover, 2026-12-18"](../tasks/backlog/features/FEAT.633.md#topic-handover-2026-12-18-house-kit-session-for-the-next-owner).
  It holds what the lab builds, the open branches, the next jobs, the follow-ups and the decisions not to reopen.
  The board topic is "Houses" (`tools/status.py brief --topic="Houses"`).
- **Design and decisions:**
  - [Bree art brief](bree-art.md)
  - [the Pony](prancing-pony-art.md)
  - [the city house kit](city-house-kit.md)
  - [implementation stages](city-house-implementation.md)
  - ADRs 0382 (the Pony at Bree scale), 0384 (city house kit), 0386 (blocks before the Bree art), 0402 (a facade is a
    finish of the wall) and 0334 (one building, one roof).

## The studies

All are in the indemma-knowledge repository. Read them before designing anything for Bree, Fornost or Tharbad.

| Study | What it gives |
|---|---|
| `readings/towns-houses-2026-12-17/house-design.md` | **The design reference.** The required house design per town and class, with quotes; the word census; the kit gap list ordered by importance ("What the kit has and lacks"). It covers Bree, the Bree-land villages, Fornost, Tharbad and the Beorning settlements. |
| `readings/towns-houses-2026-12-17/prompts.md` | 10 picture prompts (not yet rendered) |
| `readings/looksmax-2026-12-18-summary.md` | **The summary of the 2026-12-18 looksmaxing studies.** The three towns side by side, what the kit must do per town, and the kit gaps' state after slice 20. |
| `readings/bree-2026-12-18/` | Bree: `streets.md`, `houses.md` (section 7: the design brief, rules marked D demanded, A allowed, F forbidden), `layout.md` (32 layout fixes and the open single-room questions), `inside.md`, `pictures/` (6) |
| `readings/fornost-2026-12-18/` | Fornost, the same four readings and 6 pictures |
| `readings/tharbad-2026-12-18/` | Tharbad, the same four readings and 6 pictures |

On 2026-12-18 the 2026-12-18 studies were on the knowledge branch `readings/looksmax-1218`. Pushing that branch to the
knowledge main was refused to the session by its auto-mode guard. Merge it before relying on the main.

The originals of the pictures are in `keep/image-batches/looksmax-1218/` (studies) and
`keep/image-batches/house-ideas-2026-12-17/` (the concept pictures, among them `narrow-row-bree.png`, the user's
reference for Bree rows).

## Tickets

| Ticket | What | State, 2026-12-18 |
|---|---|---|
| [FEAT.633](../tasks/backlog/features/FEAT.633.md) | Bree house kit: the lab, then the Pony block, then Bree | lab slices 1-20 landed; next the Bree face |
| [FIX.1172](../tasks/backlog/fixes/FIX.1172.md), [MAPEDIT.1450](../tasks/backlog/mapedits/MAPEDIT.1450.md) | the Pony as five Bree town rooms, no shell, no miniature | in verification |
| [MAPEDIT.1453](../tasks/backlog/mapedits/MAPEDIT.1453.md) | the Bree facade layer drawn over other walls; the upper storey comes back as the kit's wall finish | open |
| [FIX.1231](../tasks/backlog/fixes/FIX.1231.md) | wall art by the lab's mural rule (172 pictures) | branch `feat/lab-mural-pictures-1217` reviewed; waits for its store push and a package with a bake |
| [FIX.1234](../tasks/backlog/fixes/FIX.1234.md) | a four-way joint gets a column | open |
| [FIX.1235](../tasks/backlog/fixes/FIX.1235.md) | wall depth and post projection in one place | open |
| [FEAT.652](../tasks/backlog/features/FEAT.652.md) | castle, tower and elven kits on the kit's mechanics | open, after FEAT.633 |

Related tickets that stay in their own goals: FIX.797 (the model chooser; goal 2, Houses and Landmarks), FEAT.399 (its
building pieces wait for this kit; goal 2, Low-poly models), FEAT.634 (paving scale; goal 8) and FEAT.200 (settlements
as icons).

## Order

1. **The Bree face.**
   - framing patterns per bay;
   - infill and paint per bay;
   - window sets;
   - every house a bit different (the user: "Every house should be a bit individual?");
   - fix the blank upper street fronts.
2. **Roof details.** Dormers, a cross gable, and the ridge sag on old houses.
3. **The Bree streets fixture.** Build the lab town from Bree's real rooms around the Prancing Pony: cells, exits,
   street widths from `streets.md`, house types from `houses.md`. Decide the study's open single-room questions from the
   words and record why.
4. **Pictures and the user's look.** Captures of the materials trial (`feat/lab-materials-1217`) and of the Bree
   fixture.
5. **The Pony block in the game.** Then Bree.
6. **The stone families.** Fornost: stone, flat roofs with parapets and thatch, no jetties. Tharbad: stone rows, board
   gables, walkable roofs. Then FEAT.652.

Dunland huts and hobbit smials: the kit builds only their insides, later (the user, 2026-12-18).


## Topic acceptance

On 2026-12-20 the user put the rollout on hold during Bree testing. “Do not push out into the wild yet.
Research, refine, get ready.” “But first we will have to fix the bugs”. Coordinator confirmation 4704bfdf0eed covers
b8003c82d8. The miniature is local WIP 5e6605efd0. Do not expand city or cultural kits during the hold.
The December 18 sequence above resumes only after the bugs and release of the hold.

- Establish a single floor datum for terrain, door, building and roof. Check placed vertices at street level on flat
  and rising plots, including adjacent rooms at different heights. The West Gate view must show the ground storey.
- Each occupied wall stretch owns one structure, both finishes and the same real openings (ADRs 0234, 0402 and 0403).
  On entry only visibility changes. The jamb, leaf, sill, foundation and ground stay put. Closed, open, secret and
  shared ways keep their interaction and clearance. Leave squeezed plots, walkable roofs and special models intact.
- Treat the interior finish separately from terrain overlap. Check material scale and filtering from the doorway
  and in cutaway, then move the camera and re-enter from cache. No doubled surfaces or flashes.
- One town representation occupies its accepted socket. Verify each approach, land contact, visibility and return
  before retiring the prior representation. A second icon on the road fails even if the new houses look correct.
- Keep the five reports below independently verifiable. Evidence comes from the affected prototype and the corrected
  build at matched cameras. A pass on main without the prototype cannot clear them.

### Bree triage order, 2026-12-20

1. MAPEDIT.1478, buried West Gate buildings. Trace the floor through export, layout and rendering first.
2. MAPEDIT.1480, moving interior walls, and MAPEDIT.1481, street flicker. Isolate geometry owners before changing texture work.
3. MAPEDIT.1479, pixelated interior finish. Compare like materials on the two faces after placement is stable.
4. MAPEDIT.1477, duplicate town. Use the existing special-place socket, with the old composition removed in the same change.

The automatic single-house fixture also needs an opening audit before release. At 5e6605efd0 the Bree export includes
28 automatic singles. Of these, 16 have their only cardinal exit to an open room on a different side from the fixed
south door, six have a south exit and six need separate investigation. Check offsets even when the direction matches.

### Prototype boundary, 2026-12-20

The user in the House Kit chat asked to fix Bree in this order, “First the sinking houses, then the walls and doors.
Keep it all on the prototype branch until I have checked it again.” The user also said “I am actually almost happy
with how fornost looks from the outside, i.e with the entrance. May be do not change that”. Preserve the current
Fornost outside view and entrance. Check that shared code leaves that path unchanged. No city rollout or landing.
