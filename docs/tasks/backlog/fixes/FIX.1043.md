---
id: "FIX.1043"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "211c67cc1a82 2026-12-10"
proven: "470966baa114 2026-12-11 discovery_smoke,door_ways_down_smoke,door_words_smoke,doors_smoke,ground_build_smoke,outdoor_doors_smoke"
closed: "2026-12-12"
---

# FIX.1043 — Discovery on: the ground worker hides a secret road found from the way's other face (ground_build_smoke red on main)
## Goal and scope

With Discovery on, a secret way found from one face is known from both (way.secret, the user 2026-12-09). The
main thread asks DiscoveryPolicy.way_found, which reads the way row's faces; the ground workers (GroundTable.batch,
GroundRaster, SecretWays offsets) read `policy.secrets` raw, which held only the face the player found. So the
far room's road stayed hidden in the worker's buffer while the main thread drew it: ground_build_smoke "Discovery on:
the worker's buffer is the instances' of the main thread's record" red on main 146e2f17b6 (reported by Bake
reshaping, 2026-12-10).

Fact and owner: way.secret -> src/runtime/profile/discovery_policy.gd (secret_known).

## Acceptance

- The secrets store means what the owner means: a found secret is held on every face of its way row, written by
  DiscoveryPolicy.configure() and learn() through one DiscoveryPolicy.faces(); raw readers agree with way_found.
- ground_build_smoke green.

## Validation

ground_build_smoke, discovery_smoke, doors_smoke, door_words_smoke, outdoor_doors_smoke, door_ways_down_smoke;
quick_gate.

## Decisions and evidence

Failure log: <storage>/tmp/lp-smokes/main-gb/ground_build_smoke.log. Likely from 0477602ea1 (secrets asked of one
owner, row faces). The policy keeps its catalogue as a weakref (catalogue.discovery holds the policy).
discovery_controller.learn_discovery_secret still records the reverse exit in the saved knowledge: persistence, left.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/secret-faces
Implemented: DiscoveryPolicy.faces(); configure() and learn() store every face.
Validation: pending
Next action: run the validation tests, gate, hand over.
Blockers / unverified: none
