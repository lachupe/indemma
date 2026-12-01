#!/usr/bin/env bash
# Refuses a bad hand-over and prints the paste-ready "Done" line: tools/handover_check.py's head says the checks.
#   tools/handover_check.sh [--what=TEXT] [--left=TEXT] [--max-behind=N] [--no-fetch]
exec python3 "$(dirname "${BASH_SOURCE[0]}")/handover_check.py" "$@"
