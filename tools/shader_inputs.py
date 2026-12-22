#!/usr/bin/env python3
"""Count the texture inputs of every shader under src/, per variant and renderer family.

    python3 tools/shader_inputs.py                 # a table: shader, variant, renderer, declared, used
    python3 tools/shader_inputs.py --json          # the same rows as data
    python3 tools/shader_inputs.py --over=16       # only the rows over 16 declared
    python3 tools/shader_inputs.py --write-report  # write the base-variant counts to data/render/shader_inputs.json

A shader is read as the engine reads it: comments stripped, `#include "res://..."` followed, `#define`, `#undef`, `#ifdef`,
`#ifndef`, `#if`, `#elif`, `#else`, `#endif` evaluated (`defined(X)`, `&&`, `||`, `!`, `==`, `!=`, and CURRENT_RENDERER against
RENDERER_COMPATIBILITY and its siblings), once as a RenderingDevice renderer (`rd`, read as Forward+), once as `mobile`
and once as `compatibility`. "Declared" is every `uniform`, `global uniform` or `instance uniform` of a `sampler*` type (an array counts
its size); "used" is those whose name is read in code reachable from `vertex`, `fragment`, `light` or `sky`. The engine's own
textures (shadow atlases, lightmaps) come on top of both and are not counted.

Variants made in code by defines in front of a shader are listed in tests/shader_inputs_ratchet.json ("variants"):
one place to name a new one; the land's variants are shader files of their own (each with its saved material, tools/shader_materials.py). The base variant (no defines) is always counted.
"""
import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
DATA = os.path.join(ROOT, 'tests', 'shader_inputs_ratchet.json')
REPORT = os.path.join(ROOT, 'data', 'render', 'shader_inputs.json')
FAMILIES = ('rd', 'mobile', 'compatibility')
ENTRY_POINTS = ('vertex', 'fragment', 'light', 'sky')
RENDERER_NAMES = {'RENDERER_COMPATIBILITY': 'compatibility', 'RENDERER_MOBILE': 'mobile', 'RENDERER_FORWARD_PLUS': 'forward_plus'}
CURRENT = {'rd': 'forward_plus', 'mobile': 'mobile', 'compatibility': 'compatibility'}
REPORT_FAMILIES = {'rd': 'forward_plus', 'mobile': 'mobile', 'compatibility': 'gl_compatibility'}
BASE = 'base'


def strip_comments(text):
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':
            j = i + 1
            while j < n and text[j] != '"' and text[j] != '\n':
                j += 1
            out.append(text[i:j + 1])
            i = j + 1
        elif text.startswith('//', i):
            j = text.find('\n', i)
            i = n if j < 0 else j
        elif text.startswith('/*', i):
            j = text.find('*/', i + 2)
            j = n if j < 0 else j + 2
            out.append('\n' * text.count('\n', i, j))
            i = j
        else:
            out.append(c)
            i += 1
    return ''.join(out)


def evaluate(expr, defines, family):
    def defined(match):
        return 'True' if (match.group(1) or match.group(2)) in defines else 'False'
    expr = re.sub(r'defined\s*\(\s*(\w+)\s*\)|defined\s+(\w+)', defined, expr)

    def word(match):
        name = match.group(0)
        if name in ('True', 'False'):
            return name
        if name == 'CURRENT_RENDERER':
            return repr(CURRENT[family])
        if name in RENDERER_NAMES:
            return repr(RENDERER_NAMES[name])
        value = defines.get(name)
        if value is None:
            return '0'
        return value if re.fullmatch(r'-?\d+', value.strip()) else '1'
    expr = re.sub(r"'[^']*'|[A-Za-z_]\w*", lambda m: m.group(0) if m.group(0).startswith("'") else word(m), expr)
    expr = expr.replace('&&', ' and ').replace('||', ' or ')
    expr = re.sub(r'!(?!=)', ' not ', expr)
    if re.search(r'[^\s\w\'()=<>!+\-*/%]', expr.replace(' and ', '').replace(' or ', '')):
        raise ValueError('unsupported #if expression: %r' % expr)
    return bool(eval(expr, {'__builtins__': {}}, {}))


def preprocess(path, defines, family, seen_depth=0):
    if seen_depth > 32:
        raise ValueError('include loop at %s' % path)
    with open(path, encoding='utf-8') as handle:
        return preprocess_text(strip_comments(handle.read()), path, defines, family, seen_depth)


def preprocess_text(text, path, defines, family, seen_depth=0):
    out = []
    stack = []
    for raw in text.split('\n'):
        line = raw.strip()
        match = re.match(r'#\s*(\w+)\s*(.*)$', line)
        if not match:
            if all(frame['on'] for frame in stack):
                out.append(raw)
            continue
        directive, rest = match.group(1), match.group(2).strip()
        live = all(frame['on'] for frame in stack)
        if directive in ('if', 'ifdef', 'ifndef'):
            if not live:
                stack.append({'on': False, 'taken': True})
                continue
            if directive == 'ifdef':
                value = rest.split()[0] in defines
            elif directive == 'ifndef':
                value = rest.split()[0] not in defines
            else:
                value = evaluate(rest, defines, family)
            stack.append({'on': value, 'taken': value})
        elif directive == 'elif':
            frame = stack[-1]
            parent = all(f['on'] for f in stack[:-1])
            if frame['taken'] or not parent:
                frame['on'] = False
            else:
                frame['on'] = evaluate(rest, defines, family)
                frame['taken'] = frame['on']
        elif directive == 'else':
            frame = stack[-1]
            frame['on'] = not frame['taken']
            frame['taken'] = True
        elif directive == 'endif':
            stack.pop()
        elif not live:
            continue
        elif directive == 'define':
            parts = rest.split(None, 1)
            if parts:
                defines[parts[0]] = parts[1].strip() if len(parts) > 1 else '1'
        elif directive == 'undef':
            defines.pop(rest.split()[0], None)
        elif directive == 'include':
            target = re.match(r'"res://([^"]+)"', rest)
            if not target:
                raise ValueError('%s: an include that is not res://: %r' % (path, rest))
            out.append(preprocess(os.path.join(ROOT, target.group(1)), defines, family, seen_depth + 1))
        else:
            out.append(raw)
    if stack:
        raise ValueError('%s: #if without #endif' % path)
    return '\n'.join(out)


def top_level(code):
    """Yield (head, body) for each depth-0 statement: body is the braces' inside, or None for a `;` statement."""
    depth = 0
    head = []
    body_start = 0
    paren = 0
    for i, c in enumerate(code):
        if depth == 0:
            if c == '(':
                paren += 1
            elif c == ')':
                paren -= 1
            if c == ';' and paren == 0:
                yield ''.join(head).strip(), None
                head = []
                continue
            if c == '{':
                depth = 1
                body_start = i + 1
                continue
            head.append(c)
        else:
            if c == '{':
                depth += 1
            elif c == '}':
                depth -= 1
                if depth == 0:
                    yield ''.join(head).strip(), code[body_start:i]
                    head = []


UNIFORM = re.compile(r'^(?:(?:global|instance)\s+)?uniform\s+(?:(?:lowp|mediump|highp)\s+)?(sampler\w+)\s+(\w+)\s*(?:\[\s*(\w+)\s*\])?')
CONST_INT = re.compile(r'^const\s+(?:i)?int\s+(\w+)\s*=\s*(\d+)\s*$')
FUNCTION = re.compile(r'^[\w\[\]]+\s+(\w+)\s*\([^)]*\)$', re.S)


def functions_of(code):
    found = {}
    for head, body in top_level(code):
        if body is not None:
            match = FUNCTION.match(' '.join(head.split()))
            if match:
                found[match.group(1)] = body
    return found


def reachable(functions, entries=ENTRY_POINTS):
    reach = set()
    todo = [name for name in entries if name in functions]
    while todo:
        name = todo.pop()
        if name in reach:
            continue
        reach.add(name)
        for word in set(re.findall(r'[A-Za-z_]\w*', functions[name])):
            if word in functions and word not in reach:
                todo.append(word)
    return reach


def defined_in(path):
    with open(path, encoding='utf-8') as handle:
        text = strip_comments(handle.read())
    text = '\n'.join(line for line in text.split('\n') if not line.strip().startswith('#'))
    return set(functions_of(text))


def analyse(code):
    consts = {}
    declared = {}
    for head, body in top_level(code):
        if body is None:
            const = CONST_INT.match(' '.join(head.split()))
            if const:
                consts[const.group(1)] = int(const.group(2))
            if re.search(r'\buniform\b', head) and re.search(r'\bsampler', head):
                found = UNIFORM.match(' '.join(head.split()))
                if not found or re.match(r'\s*,', ' '.join(head.split())[found.end():]):
                    raise ValueError('a texture uniform this tool cannot read: %r' % head)
                size = found.group(3)
                count = 1 if size is None else (int(size) if size.isdigit() else consts[size])
                declared[found.group(2)] = count
    functions = functions_of(code)
    reach = reachable(functions)
    words = set()
    for name in reach:
        words.update(re.findall(r'[A-Za-z_]\w*', functions[name]))
    used = sum(count for name, count in declared.items() if name in words)
    return sum(declared.values()), used


def load_data(path=DATA):
    with open(path, encoding='utf-8') as handle:
        return json.load(handle)


def shaders():
    found = []
    for folder, _dirs, files in os.walk(os.path.join(ROOT, 'src')):
        for name in files:
            if name.endswith('.gdshader'):
                found.append(os.path.relpath(os.path.join(folder, name), ROOT).replace(os.sep, '/'))
    return sorted(found)


def count_all(data=None):
    data = data or load_data()
    rows = []
    for shader in shaders():
        variants = [{'name': BASE, 'defines': []}] + data.get('variants', {}).get(shader, [])
        for variant in variants:
            for family in FAMILIES:
                defines = {name: '1' for name in variant['defines']}
                code = preprocess(os.path.join(ROOT, shader), defines, family)
                declared, used = analyse(code)
                rows.append({'shader': shader, 'variant': variant['name'], 'renderer': family, 'declared': declared, 'used': used})
    return rows


def key_of(row):
    return '%s::%s::%s' % (row['shader'], row['variant'], row['renderer'])


def report_of(rows):
    report = {family: {} for family in REPORT_FAMILIES.values()}
    for row in rows:
        if row['variant'] != BASE:
            continue
        report[REPORT_FAMILIES[row['renderer']]]['res://' + row['shader']] = [row['declared'], row['used']]
    return report


def report_text(rows):
    return json.dumps(report_of(rows), sort_keys=True, separators=(',', ':')) + '\n'


def check(rows, data):
    """What breaks the rule: a row over the limit with no ceiling or over its ceiling, a ceiling above its present count
    (lower it in the change that lowers the count), a ceiling naming a row that no longer exists."""
    limit = data['limit']
    ceilings = data.get('ceilings', {})
    present = {key_of(row): row['declared'] for row in rows}
    found = []
    for key, declared in sorted(present.items()):
        if declared > limit and key not in ceilings:
            found.append('%s declares %d texture inputs, over %d' % (key, declared, limit))
        elif key in ceilings and declared > ceilings[key]:
            found.append('%s declares %d texture inputs, over its ceiling %d' % (key, declared, ceilings[key]))
    for key, ceiling in sorted(ceilings.items()):
        if key not in present:
            found.append('ceiling %s names a shader variant that is not counted' % key)
        elif ceiling > present[key]:
            found.append('ceiling %s is %d but the count is %d: lower it' % (key, ceiling, present[key]))
        elif present[key] <= limit:
            found.append('ceiling %s is for a count of %d, within %d: remove it' % (key, present[key], limit))
    return found


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--json', action='store_true', help='rows as JSON')
    parser.add_argument('--over', type=int, default=None, help='only rows declaring more than N')
    parser.add_argument('--lower-ratchet', action='store_true', help='write the present counts of the listed ceilings into the data file (only lowers)')
    parser.add_argument('--write-report', action='store_true', help='write the base-variant counts to data/render/shader_inputs.json')
    args = parser.parse_args(argv)
    rows = count_all()
    if args.write_report:
        os.makedirs(os.path.dirname(REPORT), exist_ok=True)
        with open(REPORT, 'w', encoding='utf-8') as handle:
            handle.write(report_text(rows))
        return 0
    if args.lower_ratchet:
        data = load_data()
        present = {key_of(row): row['declared'] for row in rows}
        for key in list(data['ceilings']):
            if key not in present or present[key] <= data['limit']:
                del data['ceilings'][key]
            else:
                data['ceilings'][key] = min(data['ceilings'][key], present[key])
        with open(DATA, 'w', encoding='utf-8') as handle:
            json.dump(data, handle, indent=1)
            handle.write('\n')
        return 0
    if args.over is not None:
        rows = [row for row in rows if row['declared'] > args.over]
    if args.json:
        json.dump(rows, sys.stdout, indent=1)
        print()
        return 0
    width = max([len(row['shader']) for row in rows] + [6])
    vwidth = max([len(row['variant']) for row in rows] + [7])
    print('%-*s  %-*s  %-13s  %8s  %4s' % (width, 'shader', vwidth, 'variant', 'renderer', 'declared', 'used'))
    for row in rows:
        print('%-*s  %-*s  %-13s  %8d  %4d' % (width, row['shader'], vwidth, row['variant'], row['renderer'], row['declared'], row['used']))
    return 0


if __name__ == '__main__':
    sys.exit(main())
