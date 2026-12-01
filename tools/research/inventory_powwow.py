#!/usr/bin/env python3
"""Read-only lexical inventory. Never evaluate or execute a Powwow configuration.
Usage: python3 tools/research/inventory_powwow.py SOURCE_DIRECTORY OUTPUT_DIRECTORY
Counts source definitions, not effective runtime objects. Private knowledge text is not copied.
"""
import collections, hashlib, json, pathlib, re, sys
root, dest = map(pathlib.Path, sys.argv[1:3])
dest.mkdir(parents=True, exist_ok=True)
private = {'pow/characters.txt', 'pow/hiddens.txt', 'pow/arda.haf'}
loaded = ['m', 'pow/binds.pow', 'pow/elestir.pow', 'pow/condition.pow',
          'pow/lockpicks.pow', 'pow/doors.pow', 'pow/herbs.pow', 'pow/magsubs.pow',
          'pow/group.pow', 'pow/magic.pow', 'pow/pandora.pow', 'pow/scrolls.pow', 'pow/oldbinds']
manifest, definitions, occurrences, data_rows, other_lines, translations = [], [], [], [], [], []
pat = re.compile(r'#(alias|bind|action|act|in|mark)\b\s*(.*)')
for path in sorted(root.rglob('*')):
    if not path.is_file(): continue
    rel = path.relative_to(root).as_posix()
    raw = path.read_bytes()
    meta = {'path':rel, 'bytes':len(raw), 'sha256':hashlib.sha256(raw).hexdigest(),
            'baseline_load_index':loaded.index(rel) if rel in loaded else None}
    if b'\0' in raw:
        meta.update(kind='binary', inspected='metadata only; never executed'); manifest.append(meta); continue
    try: s=raw.decode('utf-8'); enc='utf-8'
    except UnicodeDecodeError: s=raw.decode('latin-1'); enc='latin-1'
    lines=s.splitlines(); meta.update(lines=len(lines), encoding=enc)
    if rel in private:
        meta.update(kind='private reference data', nonempty_lines=sum(bool(x.strip()) for x in lines), inspected='structure only; contents not exported')
        manifest.append(meta); continue
    meta['kind']='terminal translations' if rel=='XTerm.powwow' else 'launcher' if rel=='xmume' else 'configuration'
    manifest.append(meta)
    for lineno, line in enumerate(lines,1):
        t=line.strip()
        if not t or re.match(r'#\(\s*"',t): continue
        digest=hashlib.sha256(line.encode(enc)).hexdigest()
        if rel=='XTerm.powwow':
            if '<Key>' in line: translations.append({'file':rel,'line':lineno,'translation':line.strip()})
            continue
        m=pat.match(t)
        if m:
            kind, tail=m.groups(); kind={'act':'action'}.get(kind,kind)
            # Store identifiers/locations, not personal payloads or shell command bodies.
            name = re.split(r'[\s=]', tail, maxsplit=1)[0]
            if kind=='action': name=re.sub(r'^[><%+\-=]+','',tail.split()[0])
            if kind=='mark': name=tail.split('=',1)[0]
            entry={'file':rel,'line':lineno,'kind':kind,'name':name,'source_line_sha256':digest,
                   'baseline_file':rel in loaded}
            if kind=='bind':
                head=tail.split('=',1)[0].split(maxsplit=1)
                entry['sequence']=head[1] if len(head)>1 else None
            if kind=='action':
                entry['initial_state']='disabled' if re.match(r'[>%]?-',tail) else 'enabled/default'
                entry['has_definition_body']='=' in tail
            if kind=='alias':
                body=tail.split('=',1)[1] if '=' in tail else ''
                entry['positional_arguments']=sorted(set(re.findall(r'\$(?:\()?([0-9])',body)))
                entry['named_variables']=sorted(set(re.findall(r'\$\{?([A-Za-z_][A-Za-z_0-9]*)',body)))
                entry['contains_dynamic_execution']='#exe' in body
                entry['contains_shell']='# !' in body or '#!' in body
            definitions.append(entry)
        else:
            word=t.split()[0]
            if word in {'hnam','hdsc','sdsc','ldsc','keyname','keyhelp','keyhelp2','key_message','formula','transla'}:
                data_rows.append({'file':rel,'line':lineno,'kind':word,'source_line_sha256':digest})
            else:
                other_lines.append({'file':rel,'line':lineno,'kind':'expression' if word.startswith('#(') else word if word.startswith('#') else 'invocation', 'source_line_sha256':digest})
        # These are lexical mentions, including toggles, templates and quoted code, NOT extra definitions.
        for nested in re.finditer(r'#(alias|bind|action|act|ac|in)\b',line):
            if m and nested.start()==len(line)-len(line.lstrip()): continue
            occurrences.append({'file':rel,'line':lineno,'column':nested.start()+1,'directive':nested.group(1)})
counts=collections.Counter(d['kind'] for d in definitions)
obj={'schema':1,'date':'2026-10-10','source_root':str(root),
     'method':'Lexical source inventory; definitions are top-level lines, not runtime evaluation. Duplicate definitions retained. Nested mentions can be toggles or code templates. Source bodies and private reference data not copied.',
     'baseline_load_order':loaded,'manifest':manifest,'counts':dict(counts),'definitions':definitions,
     'nested_directive_mentions':occurrences,'data_rows':data_rows,'other_noncomment_lines':other_lines,'terminal_translations':translations}
(dest/'inventory.json').write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n')
md=['# Powwow source inventory — 10 October 2026','',
    'Generated by `tools/research/inventory_powwow.py`. This is a source index, not a runtime import. Duplicates and optional files are deliberately retained. See the audit (archive: powwow/powwow-gameplay-audit-2026-10-10.md, git tag docs-archive-2026-10-21) for interpretation. The JSON contains exact locations, source hashes, key sequences, alias argument/variable references, nested directive mentions, table rows and terminal translations. Private reference text and definition bodies remain in the original files.','',
    f'{len(manifest)} files; '+', '.join(f'{v} {k} definitions' for k,v in sorted(counts.items()))+'.','',
    '## File coverage','', '| File | Lines | Base load order | Kind |', '|---|---:|---:|---|']
for f in manifest:
    md.append(f"| `{f['path']}` | {f.get('lines','—')} | {f['baseline_load_index'] if f['baseline_load_index'] is not None else 'optional / reference'} | {f['kind']} |")
md.extend(['','## Complete definition index','', 'Numbers after names are one-based lines in `../powwow/<file>` (beside the repository). `action` includes the abbreviated `#act`; nested mentions are separately indexed in JSON. No claim is made that every listed optional definition was loaded in a historical session.',''])
for f in manifest:
    ds=[d for d in definitions if d['file']==f['path']]
    if not ds: continue
    md.extend([f"### {f['path']}",''])
    for kind in ['alias','bind','action','in','mark']:
        ds2=[d for d in ds if d['kind']==kind]
        if ds2:
            md.append('**'+kind+'**: '+', '.join('`'+d['name'].replace('`','\\`')+'` L'+str(d['line']) for d in ds2)+'.')
            md.append('')
md.extend(['## Generated tables and nested code','', '| File | Data row kinds and counts | Nested directive mentions |','|---|---|---:|'])
for f in manifest:
    rows=collections.Counter(r['kind'] for r in data_rows if r['file']==f['path'])
    ns=sum(r['file']==f['path'] for r in occurrences)
    if rows or ns: md.append(f"| `{f['path']}` | "+', '.join(f'{k}: {v}' for k,v in rows.items())+f' | {ns} |')
md.extend(['','Nested mentions include dynamically generated herb/key actions, action enable/disable commands and timers within aliases. They are not additive runtime counts. Private reference files have manifests only; their absence from the definition index is intentional.',''])
(dest/'inventory.md').write_text('\n'.join(md))
print(json.dumps({'files':len(manifest),'definitions':dict(counts),'table_rows':dict(collections.Counter(r['kind'] for r in data_rows)),'nested_mentions':len(occurrences),'terminal_translations':len(translations)},indent=2))
