---
id: "FEAT.779"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.779 — Showcase page for the alpha: main page, details page, new pictures
## Goal and scope

Request (the user, 2026-12-25): "We will have a little alpha-release, asking people to join for testing. So I want to
create a new showcase." "see how we could reduce it, greatly. Focus on the main stuff." "May be add something like
\"details\" button, not a big one, which leads you on a page, where a bit more is explained about the map, the views,
how its made etc. But also not for a developer, but old player." "Plan the shots. [...] Land one track for your shots."

Outcome: a short main page for MUME players who may test the alpha, and a details page for an old player, both with new
pictures. The old showcase page stays as it is.

Plan and topic acceptance: [showcase track](../../../plan/showcase-track.md).

## Acceptance

- The main page and the details page meet the track's topic acceptance.
- The user picked every picture.

## Validation

The user looks at both pages and at the candidate pictures. No tests: pages and pictures only.

## Decisions and evidence

Page source and pictures stay outside this repository until the host is chosen (open).

## Handoff / resume

Updated: 2026-12-25
Implemented: the plan and the shot list.
Next action: capture 2-3 candidates per slot.
Blockers / unverified: the host and publishing wait for the user.

## State 2026-12-26

Draft page with main, details and candidate views is up, private to the user (https://claude.ai/artifact/E9EwSKgQuZmzbBcgHws8tP); the user edits and comments inside it, so the artifact is the source (source folder keep/showcase/alpha, its build.py disabled). The user picked several candidates there. Open: Discovery shot (Idwar's explored Fornost, shooting now), new Details views and barley-room picture, whole-world view, duplicate Bree street, host (GitHub Pages recommended, not confirmed). Faults the user or the shots showed, not ticketed yet, asked: straight water edges at the Great Causeway, something hanging behind the cave wall in the Redhorn chamber, two Prancing Pony signs, smeared Weathertop, ugly Hobbiton icon, Durin's Tower cut open seen from the south. Nothing closed or verified.

## Test version up 2026-12-26

The user: 'Ok, deploy this as a test version'. Host: GitHub Pages, https://lachupe.github.io/indemma/, branch gh-pages of lachupe/indemma (site files only, noindex, fonts shipped). Public copy built in keep/showcase/alpha/site from the artifact page without the picks view and hidden pictures. Screenshots on hold until the foliage and tree updates are in.
