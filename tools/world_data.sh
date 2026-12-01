#!/usr/bin/env bash
# Moved to the shared store (FEAT.47, 2026-10-18): the map, the Arda inputs and the fine grid are in the private
# repository indemma-store beside the checkout, recorded in data/store.json; tools/store.sh check | pull | push.
# The branch world-data and data/world/world_data.json are obsolete: the branch is kept until both machines have
# pulled from the store, then deleted.
echo "tools/world_data.sh: moved to tools/store.sh (FEAT.47; docs/setup.md)" >&2
exec "$(dirname "${BASH_SOURCE[0]}")/store.sh" "$@"
