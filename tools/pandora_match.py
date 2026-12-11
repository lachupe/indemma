#!/usr/bin/env python3
"""CLI of the Pandora matcher (the library, its documentation and its usage text are bake/inputs/pandora_match.py).

    tools/pandora_match.py --all | --area=NAME [--report] | --holdout | --selftest
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs.pandora_match import main  # noqa: E402

if __name__ == '__main__':
    sys.exit(main())
