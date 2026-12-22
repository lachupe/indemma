---
id: "FIX.88"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.88"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1553-1572"
closed: "2026-10-12"
---

# FIX.88 `found run` fails its own step-5 check on main with nothing proposed

## Current triage

Found migration reference fixed; sole listed remainder (S18 apart IDs) fixed by FIX.102.

Evidence: ["TODO.md:1553", "TODO.md:1384 FIX.102", "CHANGELOG.md:2493 2026-10-08"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1553–1572

- **FIX.88 `found run` fails its own step-5 check on main with nothing proposed** (F H · U M · I M · C M) *met on the
  map-editing block, 2026-10-08, desktop; described, not chased*: on an untouched worktree of origin/main (ead09fa5)
  `tools/found.gd -- --map=adra.xml run` ends "the diff has 0 entries" and then "the migration check FAILED, 3
  differences: the fit answers differ; the layout's fingerprint differs (the rules' ids matched to the stored ones);
  the moved differ", exit 1. So the map laid out from the stored form does not stand as the rules lay it out, or the
  check compares wrongly, and a run that proposes nothing cannot bring found.json's header up to date ("a run that
  proposes nothing brings the header up to date by itself" never happens). On the block's branch the run's entries
  were accepted (`accept --all`, which writes the header), the two hand rejections that followed changed the layers'
  hash again, and the header's `layout_inputs` and `placements` were then set by hand to the values the last run
  wrote into `.found/found.next.json` (its diff was empty); `found bake-input` and tests/found_fresh_smoke.gd pass.
  To find: which of fit answers, fingerprint and moves differs first and since which landing (found.json on main was
  made 2026-10-08T00:56).
  **Done 2026-10-08 (branch found):** one cause for the three: the run laid its reference out under the rules' names of
  the day, where a hand's statement under a stored id does not bind (tools/found_gd/steps/found_tool.gd lay_out(), adopt_ids off). The
  reference is now this run's spaces under its own matched ids (`matched_rules()`, `LayoutPipeline.Options.rules`);
  eight `placed` answers the file had kept from the wrong reference accepted (no room of the map moves); a failed
  check names the spaces and rooms. A run with nothing proposed refreshes the header itself (2.22's guard closed), and
  `tools/found_refresh.sh` is the one command after a layer changed (docs/r4-found-layer.md, "The refresh").
  Left, said by every run: S-18 reads the hand's apart ids by today's name (SpaceRules._apart_ids in run()), so eight
  hand entries under stored ids that are not today's do not keep their space apart from the one-place merge.
