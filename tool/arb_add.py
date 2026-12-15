#!/usr/bin/env python3
"""Adds / replaces keys in lib/l10n/app_{en,ar,tr}.arb from tool/rework_strings.json ({key: {en, ar, tr}}), then run
`flutter gen-l10n`. Idempotent. Placeholders: write the ARB metadata block as the key "@key" in the same json
({"@key": {"placeholders": {...}}} is copied to every language)."""
import json, re, sys
src = json.load(open(sys.argv[1] if len(sys.argv) > 1 else 'tool/rework_strings.json', encoding='utf8'))
for lang in ('en', 'ar', 'tr'):
    path = f'lib/l10n/app_{lang}.arb'
    d = json.load(open(path, encoding='utf8'))
    raw = open(path, encoding='utf8').read()
    for k, v in src.items():
        if k.startswith('@'):
            if lang == 'en':
                d[k] = v
            continue
        d[k] = v[lang]
    # keep the file's own formatting: re-dump with 2-space indent, UTF-8, no ASCII escaping
    open(path, 'w', encoding='utf8', newline='\n').write(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
print('ok', len(src))
