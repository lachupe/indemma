---
name: indemma-looksmaxing
disable-model-invocation: true
description: >-
  Give one place (a temple, a keep, a halls, a village) its full look, place by place: read every room in and around
  it, draw a new layout from the words and compare it with today's, study what makes the inside special, picture rooms
  with Codex to find props, then apply the layout, prompts, doors and new floors, ceilings, columns, murals and props.
  Use for "looksmaxing", "do the Blue Mountains treatment", "make this place look right", or a place-wide look pass.
---

# Looksmaxing a place

Runs: Opus in its own worktree, one place per run; the coordinator bakes and lands. The model of the work is the Blue
Mountains survey (indemma-knowledge `readings/blue-mountains-halls-2026-11-15`) and the east priest's temple
(`readings/east-priest-temple-2026-12-10`). The user, 2026-12-10: "summarize and improve everything i wrote down and call it
looksmaxing skill, we will likely apply it place per place".

`references/` holds each step's detail and traps; read a file when its step starts, not all at once.

## Hard rules

| # | Rule |
|---|---|
| 1 | **One place, one branch, one bake.** Studies go to one indemma-knowledge folder `readings/<place>-<date>/`, game data to one Indemma branch; one bake at the end (ADR 0140), never a trial per step. |
| 2 | **The user's words win.** What the user wrote about the place (tickets, ADR, the space's evidence lines) wins over the room text. |
| 3 | **Every open ticket in the area is finished in the run.** Each MAPEDIT and FIX round the place, lower floors included, is a row of the work list; an answered question in a ticket is a decision. |
| 4 | **Exit directions are hard; sizes and positions are free.** Never invent a room the map lacks: a missing piece is a model detail. |
| 5 | **A visible layout change goes to the user before step 5.** |
| 6 | **Every room of the place is in its space before anything is drawn**, and every floor (crypts, cellars) gets the same treatment as the halls. |
| 7 | **A picture's invention is dropped.** Name the place's own ornament in each Codex prompt and forbid the rest; take from a picture only what the words support; reuse the catalogue first. |

## Workflow

1. **Read the place** — every room in and one or two exits around it, the user's words, every open ticket in the box;
   write `README.md`. Detail: [read-and-study.md](references/read-and-study.md).
2. **A new layout from the words** — draw it fresh, compare it with the game's; write `layout.md` with numbered,
   quoted fixes. Detail: [read-and-study.md](references/read-and-study.md).
3. **A case study of the inside** — floors, walls, ceilings, light, marks, per room; write `inside.md`.
   Detail: [read-and-study.md](references/read-and-study.md).
4. **Picture the rooms with Codex** — one prompt per key room, read each picture for keep, drop, have, need; write
   `pictures.md`. Detail: [pictures.md](references/pictures.md).
5. **Apply** on the Indemma branch in a fixed order — accepted layout fixes, the model, doors, prompts, new pieces, the
   area's tickets, store push, gate, PLEASE LAND. Detail: [apply.md](references/apply.md).
6. **Show it in the game** — the pictures and the reading are worth keeping and showing. Keep every picture and
   study in the knowledge folder (`pictures/`, with its prompt beside it). The user,
   2026-12-10: "embed some images in the game, similar to the zone images. Add special places images and texts". A place's
   picture and a few lines of its text can go into the game the way zone pictures do; until that exists it is a
   ticket, not part of the run.
