---
id: "A.11"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.11"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6334-6352"
closed: "2026-10-29"
---

# A.11 Freyja's zone art as the style reference

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6334–6352

- **A.11 Freyja's zone art as the style reference** (F H · U M · I H · C S) *the user, 2026-10-06*: MMapper's Description
  Panel ships 43 area paintings by Freyja ("MUME Aerial & Artistic Landscape Image Pack" v1.0.0, DALL·E 3 with her art
  direction, 1152x768 JPG), from github.com/MUME/images, shipped by MMapper with its assets (`../MMapper/build-release/assets/areas/`, installed as share/mmapper/assets/areas). They are keyed
  by normalized area name (`areas/lhun-valley.jpg`: lowercase, no leading "the ", spaces to `-`, ASCII), the same rule as
  `MMapper/src/media/DescriptionWidget.cpp`. Uses: a per-zone palette and mood reference (sky, ground, foliage, stone
  colours) for the regions' looks; a style prompt or reference image for Meshy generations of that zone; a picture in the
  area intro or menu. Terms (`LICENSE.JPG.md`): "non-commercial/fair use" for MUME MMapper, attribution to Freyja, contact
  via the MUME Discord. Decided 2026-10-06: do the zone palette and mood and the Meshy reference first, together; showing
  the picture (perhaps as the room info panel's background) is wanted later, not now; 2026-10-06 later: wanted on the zone page (FEAT.6). Open questions: whether to ask
  Freyja (Discord) for her prompts, originals and the zones not yet painted. The user contacts Freyja (2026-10-06).
  - **Painting colours measured (2026-10-06).** Median ΔE 21 between paintings, 17 between their ground halves.
    Chroma averages 21. 25 of the 43 are lit golden, which is light, not land. The paintings fall into five looks:
    dark mountains and evil places, dim warrens and marsh, olive Eriador, warm elven and Arnor stone, and bright open
    green-gold.
  - **Proposal.** Derive regions.json's `palette`, `saturation` and `ground_color` from the paintings' ground halves,
    toned muted, and show off-screen before and after captures. Later, a subtle per-look light and fog shift in
    MapLighting. Models stay neutral and are tinted at draw time; nothing is made per zone.
  - **Open questions:** go ahead with the proposal? Drop regions.json's rule that ordinary country shares one palette
    (only 5 regions have their own ground colour today)?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
