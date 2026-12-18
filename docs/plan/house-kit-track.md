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
