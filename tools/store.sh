#!/usr/bin/env bash
# The shared store (FEAT.47): the private repository indemma-store, cloned beside the main checkout, and its record
# in git, data/store.json. tools/store.sh check | pull | push | record | restore; tools/store_check.py's head says what each does.
here="$(dirname "${BASH_SOURCE[0]}")"
python3 "$here/store_check.py" "$@"; code=$?
# After a push: each world push writes the world's files as loose objects (about 1 GB), and the release two pushes back then
# has no ref. Git's auto gc counts objects, not bytes, so 9 GB of them piled up in arch's store clone (2026-11-16).
if (( code == 0 )) && [[ "${1:-}" == push ]] && [[ " $* " != *" --stage-only "* ]]; then
  store="$(python3 "$here/store_paths.py" repo)"
  if [[ -d "$store/.git" ]]; then
    git -C "$store" reflog expire --expire-unreachable=now --all 2>/dev/null
    git -C "$store" prune --expire=1.hour.ago 2>/dev/null
  fi
fi
exit $code
