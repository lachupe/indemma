---
id: "PERF.271"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Show texture ownership and marginal cost by tier across identical starts, without adding GPU and process totals."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Inventory unique texture resources, shared references and fallbacks without GPU readback."
deep_check: "Compare Low and Medium characters with the same renderer, world, atlas and shader state. Record process, swap, graphics, faults and frame time separately."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/271-study-1227"
worktree: "mume3d-study271-1227"
stage_note: "Trace loaded texture ownership without changing character quality."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-study271-1227", "branch": "perf/271-study-1227", "started": "2026-12-27T16:13:27Z"}
---

# PERF.271 — Attribute resident textures to unique resources and compare the same character tier under matched pressure
## Goal and scope

The user asked on 27 Dec “What is eating all that memory?” and pointed out the
browser and Claude workload and integrated graphics sharing main RAM. Attribute
texture allocations separately from the pre-view world in PERF.169 and the
first fill in PERF.270. Preserve the preload contract in ADR 0469 and existing
quality settings. This is a measurement ticket. PERF.156 remains closed.

## Acceptance

- Map the largest graphics allocations to unique live texture resources and asset families.
  Separate shared references, arrays, render targets, non-model images and unidentified bytes.
  Compare against the renderer monitor at warm-up, view open, first visible and settlement.
- Report character tier, model tier, atlas, renderer, shader cache state, world revision,
  background pressure and current system swap activity. Keep process RSS, swapped pages,
  proportional memory and graphics counters separate. Do not sum them as exclusive owners.
- Isolate the tier comparison on the same machine and settings. Report startup, frames,
  allocation peak and retained bytes. Do not change any default based on a file inventory.

## Validation

Check shared textures and missing tier fallback with a small resource fixture before a full run.
Avoid forcing texture readbacks in the measured start. Compare the same camera and build on
Arch first, then coordinate a controlled laptop measurement with Performance. Check that the
number of new model reads after Play remains zero.

## Decisions and evidence

The 26 Dec 12:18 laptop run used Low characters, atlas on and terrain 1. The 27 Dec
cold warm_base used Medium characters, atlas off and terrain 2. Both used Low models.
An Arch import metadata census of 267 matched character models found 712 MiB for
Medium versus 178 MiB for Low. The 534 MiB delta is S3TC file payload, not a measured
runtime saving. At first view the 27 Dec renderer reported 3,587 MiB of textures.
See storage/topics/crowd-native-1227/prod/texture-census.py and texture-census.txt,
memory-review.md and disk-review.md on Arch.

## Handoff / resume

Performance neighbours owns memory and disk investigation. Performance owns laptop scheduling.
The machine was busy before launch. Await controlled measurements before proposing a quality change.

## Character quality 27 Dec

User: “This is fine, I’d say. You see chars all the time. WOuld be nice to have them in a better quality”. Preserve Medium characters with Low model textures. Measure ownership separately.

## Note 2026-12-28

Laptop 2026-12-28: Low characters save 601 MB of textures against Medium (3,033 against 3,634 MB peak, same in 5 starts), no difference in process memory, swap or fps beyond spread. Medium peaks 2,104 MB over a 3 GiB budget, Low 1,505 MB, by the engine's count on a shared-memory Intel GPU. The owner probe was not run. storage/topics/laptop-1228/RESULTS.md
