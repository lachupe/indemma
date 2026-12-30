#!/usr/bin/env bash
set -euo pipefail
image="indemma-machine:${1:?usage: tools/image/run.sh TAG COMMAND...}"
shift
root="$(git rev-parse --show-toplevel)"
common="$(git rev-parse --path-format=absolute --git-common-dir)"
workspace="$(dirname "$(dirname "$common")")"
case "$root" in
  "$(dirname "$common")" | */indemma-landing | "${LAND_WORKTREE:-$workspace/indemma-landing}")
    echo "run.sh: not in the shared or the landing checkout; use a worktree" >&2
    exit 2 ;;
esac
own="$workspace/storage/machine-image"
mkdir -p "$own/home" "$own/scratch" "$own/cache"
options=(
  --rm -i --init --stop-timeout=600 --network=host --pid=host --ipc=host
  --security-opt seccomp=unconfined --security-opt systempaths=unconfined
  --mount type=volume,dst=/tmp --user "$(id -u):$(id -g)"
  -v /etc/passwd:/etc/passwd:ro -v /etc/group:/etc/group:ro -v /etc/localtime:/etc/localtime:ro
  -v "$workspace:$workspace:ro" -v "$common:$common" -v "$root:$root" -v "$own:$own"
  -e "HOME=$own/home" -e "SCRATCH=$own/scratch" -e "MUME_CACHE=$own/cache" -w "$PWD"
)
[[ ! -d "$common/gate-results" ]] || options+=(-v "$common/gate-results:$common/gate-results:ro")
[[ ! -d "$root/data/world" ]] || options+=(-v "$root/data/world:$root/data/world:ro")
if compgen -G '/etc/cdi/nvidia*' > /dev/null || compgen -G '/var/run/cdi/nvidia*' > /dev/null; then
  options+=(--device nvidia.com/gpu=all)
fi
[[ ! -t 0 || ! -t 1 ]] || options+=(-t)
exec docker run "${options[@]}" "$image" "$@"
