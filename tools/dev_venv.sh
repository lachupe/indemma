#!/usr/bin/env bash
# The developer tools' Python environment (tools/requirements-dev.txt: gdtoolkit's gdlint and gdformat, ruff), one per machine in
# <storage>/tools/dev-venv, outside the checkout so every worktree shares it. tools/gdlint_check.py and tools/ruff_check.py
# (and quick_gate's lint steps) find it there.
#
#   tools/dev_venv.sh            create or update it
#   tools/dev_venv.sh --show     where it is and what it holds
#
# Needs Python's venv with ensurepip (Arch: part of python; Ubuntu: the python3.X-venv package, which needs sudo).
set -euo pipefail
cd "$(dirname "$0")/.."
venv="$(python3 tools/store_paths.py storage)/tools/dev-venv"
if [[ "${1:-}" == --show ]]; then
  echo "dev venv: $venv"
  [[ -x "$venv/bin/gdlint" ]] && "$venv/bin/gdlint" --version || echo "dev venv: gdlint not installed"
  [[ -x "$venv/bin/ruff" ]] && "$venv/bin/ruff" --version || echo "dev venv: ruff not installed"
  exit 0
fi
if [[ ! -x "$venv/bin/pip" ]]; then
  mkdir -p "$(dirname "$venv")"
  if ! python3 -m venv "$venv"; then
    echo "dev_venv: python3 -m venv failed: install the venv package (Ubuntu: sudo apt install python3-venv), then run me again" >&2
    exit 1
  fi
fi
"$venv/bin/pip" install -q --disable-pip-version-check -r tools/requirements-dev.txt
"$venv/bin/gdlint" --version
"$venv/bin/ruff" --version
