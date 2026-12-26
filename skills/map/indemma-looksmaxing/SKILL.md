---
name: indemma-looksmaxing
disable-model-invocation: true
description: >-
  Give one place (a temple, a keep, a halls, a village) its full look, place by place: read every room in and around
  it, connect land, routes, buildings and interiors, draw a new layout from the words and compare it with today's,
  picture rooms with Codex to find props, apply it, then see the relationships in the game from outside and within.
  Use for "looksmaxing", "do the Blue Mountains treatment", "make this place look right", or a place-wide look pass.
---

# Looksmaxing a place

Runs: Opus in its own worktree, one place per run; the coordinator bakes and lands. The model of the work is the Blue
Mountains survey (indemma-knowledge `readings/blue-mountains-halls-2026-11-15`) and the east priest's temple
(`readings/east-priest-temple-2026-12-10`). The user, 2026-12-10: "summarize and improve everything i wrote down and call it
looksmaxing skill, we will likely apply it place per place".

`references/` holds each step's detail and traps; read a file when its step starts, not all at once.

## Start with the place

Follow the [settlement manual](../../../docs/manual/looksmaxing.md) for every settlement, including revisits.
Write the intended player experience, the route that reveals it and the parts the user wants kept.
Link the current ledger plan. Check the latest decision before reviving an old study proposal.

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
   quoted fixes. Connect the facts across rooms and scales before choosing assets.
   Detail: [read-and-study.md](references/read-and-study.md).
3. **A case study of the inside** — floors, walls, ceilings, light, marks, per room; write `inside.md`.
   Detail: [read-and-study.md](references/read-and-study.md).
4. **Picture the whole place and key rooms** — generate one **whole-place painting** in the style of Freyja's zone
   paintings (`assets/zones/areas/`) plus a short MUME-style description (matching `data/zones/zones.json`). Use this
   image (and any per-room pictures) to **enrich the place** with objects, architecture, and small details supported by
   the words (keep, drop, have, need in `pictures.md`), AND store the whole-place image and description linked to the
   **portal room number** and **place name** so the client can show it on click (inside next to the zone button, and on
   entrance click). Detail: [pictures.md](references/pictures.md).
5. **Apply** on the Indemma branch in a fixed order — ground, water and accepted layout fixes, the model, doors, prompts, new pieces, the
   area's tickets, place card (`assets/places/` + `data/places/`), store push, gate, PLEASE LAND. Detail: [apply.md](references/apply.md).
6. **Show it in the game** — replay the route in the actual game. Compare matched exterior, skyline, street and reverse
   views, plus affected entry, exit and return. Mark each relationship observed, contradicted, unverified or superseded,
   with evidence. The one review before landing judges the work against the user's words (ADR 0521); this replay is the
   study's own check. Run the [track check](../../session/indemma-track-check/SKILL.md) after each landing and verdict.
   Asset counts cannot close a place study.
7. **Keep the study** — keep every picture (room studies and the whole-place painting, with its prompt beside it) and the
   reading in the knowledge folder (`readings/<place>-<date>/pictures/`), and ensure the whole-place image and
   description are linked by portal room number and place name for the in-game click card (the user, 2026-12-10 and
   2026-12-26).
