#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
name="indemma-machine:${1:?usage: tools/image/build.sh TAG   (a new tag each time, such as 2026.12.30)}"
python3 tools/machine_lease.py check || exit 75
if docker image inspect "$name" > /dev/null 2>&1; then
  echo "build.sh: $name exists; an image is never replaced, take a new tag" >&2
  exit 2
fi
trial="indemma-machine:trial-$$"
trap 'docker image rm "$trial" > /dev/null 2>&1 || true' EXIT
nice -n 15 docker build --build-arg "IMAGE_NAME=$name" --tag "$trial" tools/image
docker run --rm --network=none "$trial" python3 /opt/indemma/start_check.py
docker tag "$trial" "$name"
docker image inspect "$name" --format 'build.sh: {{index .RepoTags 0}} {{.Id}} {{.Size}} bytes'
