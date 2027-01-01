#!/usr/bin/env python3
"""indemma store guard: refuses what a store tool from before FEAT.915 would put into the store."""
import json
import os
import subprocess
import sys

INSIDE = '.inside.json'
WORLDS = ('refs/heads/world', 'refs/heads/world-prev')
OLD_TOOL = ('the store tool of this Indemma checkout is older than the store.\n'
            '  Merge indemma\'s main into your branch, run tools/store.sh pull, then push again.')


def git(*args, check=True):
    return subprocess.run(['git', *args], check=check, capture_output=True, text=True)


def staged(*options):
    return [path for path in git('diff', '--cached', '--name-only', '--no-renames', '-z', *options).stdout.split('\0') if path]


def staged_packs():
    found = set()
    for path in staged():
        parts = path.split('/', 2)
        if parts[0] == 'packs' and len(parts) > 1:
            found.add(parts[1].removesuffix(INSIDE).removesuffix('.json') if len(parts) == 2 else parts[1])
    return sorted(found)


def pictures_held_inside():
    packs = {}
    for path in staged('--diff-filter=d'):
        parts = path.split('/', 2)
        if len(parts) == 3 and parts[0] == 'packs':
            packs.setdefault(parts[1], []).append(parts[2])
    found = {}
    for pack, paths in packs.items():
        shown = git('show', f':packs/{pack}{INSIDE}', check=False)
        index = json.loads(shown.stdout) if shown.returncode == 0 else {}
        again = [path for path in paths if path in index]
        if again:
            found[pack] = again
    return found


def put_back(pack):
    own = [f'packs/{pack}', f'packs/{pack}.json', f'packs/{pack}{INSIDE}']
    git('reset', '-q', 'HEAD', '--', *own)
    kept = [path for path in own if git('cat-file', '-e', f'HEAD:{path}', check=False).returncode == 0]
    if kept:
        git('checkout', '-q', 'HEAD', '--', *kept)
    git('clean', '-fdxq', '--', *own)


def pre_commit():
    found = pictures_held_inside()
    if not found:
        return 0
    for pack, paths in found.items():
        print(f'store: {len(paths)} pictures of the pack {pack} are kept inside its .glb files and may not be stored twice '
              f'({paths[0]})', file=sys.stderr)
    packs = staged_packs()
    for pack in packs:
        put_back(pack)
    print(f'store: nothing was committed, and the store checkout\'s copies of {", ".join(packs)} were put back: {OLD_TOOL}', file=sys.stderr)
    rest = staged()
    if rest:
        print(f'  Still there, and the next push takes them: {", ".join(rest[:3])}{" ..." if len(rest) > 3 else ""}', file=sys.stderr)
    return 1


def pre_push():
    for line in sys.stdin:
        _, sha, ref, _ = line.split()
        if ref in WORLDS and set(sha) != {'0'}:
            print(f'store: {ref} is no longer used, a baked world is a release file: {OLD_TOOL}', file=sys.stderr)
            return 1
    return 0


if __name__ == '__main__':
    sys.exit(pre_push() if os.path.basename(sys.argv[0]) == 'pre-push' else pre_commit())
