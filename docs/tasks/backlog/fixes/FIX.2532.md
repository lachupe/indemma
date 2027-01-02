---
id: "FIX.2532"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2532 — The mirror's water at 21967 reflects too dark from above on web and mobile
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Found by the map edit session, 2027-01-02

water_surface_body.gdshaderinc, about line 184; was under MAPEDIT.1822.

## Request and cause 2027-01-02

Capture rooms: 21967 Request: the map edit session's own find while MAPEDIT.1822 was checked. The Mirror's still water must give the sky back as brightly on web and mobile as on the desktop. Cause: web and mobile both run Compatibility (project.godot rendering_method.web and .mobile). There the engine decodes EMISSION from sRGB. still_sky() returned encoded light and fragment() then multiplied it by the share of sky (0.35 from above), so a share of the encoded value was taken, not of the light: about a third of the light is left from above (blue 0.065 instead of 0.215), and nearly all of it at a flat angle, where the share is close to 1. Forward+ and Mobile (the renderer) work in linear and are not touched. Fix: the share is taken first, light_out() in colour_space.gdshaderinc (fact shader.colour_space) encodes the finished light. Guard: tests/test_shader_colour_space.py forbids scaling encoded light in every shader.
