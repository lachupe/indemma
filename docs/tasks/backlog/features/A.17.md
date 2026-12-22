---
id: "A.17"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.17"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6058-6084"
closed: "2026-10-29"
---

# A.17 Animals that must move are generated on Tripo only, and only with the user's yes

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6058–6084

- **A.17 Animals that must move are generated on Tripo only, and only with the user's yes** (F H · U H · I M · C S)
  *the user, 2026-10-09: the other agent generated models for rabbit, snail, fish; "Meshy is known for not being very
  capable of rigging such models. If we'll have to regenerate the models to autorig them with tripo, the generation was
  a waste ... put a note to only generate such animals on tripo, with my approval."* Checked 2026-10-09 on main
  (0b1c955a): of the night's 35 bodies in `assets/creatures/meshy`, the 17 humanoids carry a skin (Meshy's biped rig);
  18 are static meshes with no skeleton and no clips: Bat, Beetle, Bruin, Crow, Duck_Mallard, Fish, Fornost_Cephalopod,
  Fungus, Leopard, Mouse, Rabbit, Slug, Snake, Songbird, Squirrel, Swan, Tusker, Vines. Meshy's rig is for humanoid
  bipeds only, so they cannot be rigged there. They stay as they are (they stand still in the mobs layer) until
  replaced.
  **Rule from now on:** any animal or other non-humanoid that must walk, fly, swim or crawl is made with Tripo
  (`tools/tripo/tripo.py`, docs/tripo.md: image3d, then the free `rigcheck`, `rig --type ...`, `animate`), never with
  Meshy, and only after the user approves the list and its price. Plants, fungus and still props may stay on Meshy.
  **Not wasted:** each of the 18 has its Meshy picture (`*_Meshy_Image_0.jpg` beside it; the jobs in branch
  `meshy/store`), and `tripo.py image3d JOB --from-meshy MESHYJOB` (or `--image`) makes the Tripo body from it, so only
  the Meshy 3D step is lost. Price per animal: 30 (v3.1) or 50 (P1) + rig 25 + about 10 per clip; `rigcheck` (free)
  says whether a slug, fish or snake can be rigged at all and as what.
  ~~Open questions: which of the 16 animals (not Fungus, Vines) to remake on Tripo, and with which clips; ask the user
  with the price before spending.~~
  **Done 2026-10-09** (the user approved $25 of Tripo credit; landed 8209eda9, f9fc49e0): 13 of them remade on Tripo
  from the night's full-size pictures, rigged and wired (bear, boar, lynx, rabbit, squirrel, mouse with the wolf's or
  the fox's twelve clips; beetle, snake, fish with Tripo's walk; crow, duck, songbird, swan with keyed Idle, Walk,
  Death). The slug (refused by the rig check) and the bat ("others") stay still Meshy bodies. Then 9 bodies of
  docs/tripo-generation-list.md (entries 5, 6, 7, 9, 10, 11, 13, 17), pinned in notables.json. Tripo balance 485.
  Left: the beetle stands tipped in Tripo's walk, the drake's tail curls on the wolf's clips, birds with folded wings
  have no Fly, nobody looked in the game; the list's water-drake (barely described) and tentacle (cut it from the
  kraken first) not made; the night's full-size pictures sit in storage/images/creatures/night outside git.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
