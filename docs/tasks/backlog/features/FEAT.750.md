---
id: "FEAT.750"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.750 — A Docker image with all the development software: one setup for arch, a rented machine and bakes

## Goal and scope

Request: the user, 2026-12-24, after the rented-machine trial: "Would it make sense to change the actual approach and for example provide a docker image with all the software we need?" and "But create a ticket to switch to docker container for development."
Outcome: a Dockerfile in the repository that holds the development software (Godot, Python with its packages, the Qt used to build the native libraries, build tools), used on arch and on any rented machine. Not in the image: game files and packs (large, private), GPU driver (comes from the host), keys and logins.
Depends on: none. Not started: the user is spending less (2026-12-24); the rented machine runs until 2026-12-31.

## Acceptance

- A new machine runs tests, gates and screenshots from the image and a copy of the packs, with no hand patching.
- Arch runs its tests, and bakes if the next point holds, inside the same image.
- Two bakes of one commit are compared: arch twice, then arch against another machine; differences are listed, not assumed gone.

## What the rented machine needed (2026-12-23/24, scripts in ~/mume/storage/rented/)

- Ubuntu 24.04 ships Python 3.12; the bake calls sys.monitoring functions of 3.14 (a 3.14 venv was installed).
- Qt 6 built static into /workspace/qt for libmumecore_godot.so (CMAKE_PREFIX_PATH), indemma-libs cloned beside main.
- GODOT_SILENCE_ROOT_WARNING=1; tests run as root there and some fail for it.
- No bwrap in an unprivileged container: bake step isolation needs a VM, a privileged container or a changed isolation. Trial bakes used a shim.
- The worktree check there counts every file of a pack (no store clone), so packs were sent whole.

## Findings of the bake comparison

Rented against arch: 59 of 78 output files byte identical, 19 not (decoded ones: heights off by at most 0.001). Cause not proven (different Python builds and maths libraries); NumPy and libm may also choose code by processor, which an image does not fix. 32 minutes rented against 85 on arch.

## Merged from BAKE.188 (2026-12-25)

BAKE.188 (bakes and tests in one pinned image) is closed into this ticket. Its plan: docs/plan/docker-image.md (proposal, nothing built). Its findings stay in its record: the user wants the container for baking and development on arch too; a step's interpreter record holds only Python and numpy versions; adopting it costs one full rebake and a new world pack; first check: the land step alone in the image on arch and rented, compared byte for byte.

## Note 2026-12-30

2026-12-30: requirements collected and measured in docs/plan/docker-image.md, part A (read first). Ubuntu 24.04 and the PyPI numpy with pins instead of a compiled one: 0 of 60 test calculations differ between the test machine and the rented one with the pins, 13 as the machines are. The image is the Vast instance's own image; bwrap never works in a normal instance, but works in Docker on our machines as a normal user. The packs, not the software, are the larger wait on a new machine. Evidence: <keep>/machine-image-1230/. Nothing built. Next: the user's go for step 1 (image and start check). Open: the Bake session's conditions (board fe45d4f0ad2c).

## Note 2026-12-30

2026-12-30, step 1 done: tools/image on feat/machine-image-1230 @ bc176600f7, landing gate passed, handed over for landing. Built on the test machine: indemma-machine:2026.12.31.2 (670 MB, sha256 be7385d05678), copy and review in <keep>/machine-image-1230/, not published. The step, sandbox and look-ahead tests pass in it. Vast's first start raises no package in it. The user, 2026-12-30: 'i do not want this scripts, images etc to affect bake in any way. I mean, if we change them, it is our decision. Bake does not start from 0 without data, does not rerender everything.' Not tested: Vulkan on NVIDIA in the image, a real Vast machine, a processor of another kind. Next: the user's answer on a public image, then step 2 (Vast template, setup in the repository).

## Image uploaded to GitHub's registry (2026-12-30)

The user, 2026-12-30, on publishing the image publicly as ghcr.io/lachupe/indemma-machine: "I guess push". Uploaded as ghcr.io/lachupe/indemma-machine:2026.12.31.3, digest sha256:1565a56550ac4085ee45d6c6e0b1ce9080a86b54ec3f7b71774509e4cf4bdf8a, 553 MB compressed. GitHub made the package private; the switch to public is on its settings page and cannot be undone. This version adds the licence texts and NOTICE.md and drops 115 MB of archives; all other tool files are identical to 2026.12.31.2, on which the checks ran. The first upload was refused partway ("denied"), a second one went through. Next: Vast template and start script; renting a machine to try them needs the word of the user.

## The image stays private (2026-12-30)

The user, 2026-12-30: "Lets keep it private for now". This replaces the "I guess push" for a public image: ghcr.io/lachupe/indemma-machine stays private, nobody switches it. What follows: a rented machine can load it only with a login given to Vast (a token that may only read packages), which needs the word of the user because of the rule of no keys on rented machines; without it a new machine is installed by setup.sh as before. docs/current/machine-image.md on the branch says "because the image is public" in the NOTICE.md row: to correct with the next commit of this ticket.
