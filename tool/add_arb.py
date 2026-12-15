"""Appends keys to the three ARB files: python tool/add_arb.py file.json  ({key: {en, ar, tr}} ; placeholders in meta)"""
import json, sys, collections
data = json.load(open(sys.argv[1], encoding='utf8'), object_pairs_hook=collections.OrderedDict)
for lang in ('en', 'ar', 'tr'):
    p = f'lib/l10n/app_{lang}.arb'
    d = json.load(open(p, encoding='utf8'), object_pairs_hook=collections.OrderedDict)
    for k, v in data.items():
        d[k] = v[lang]
        if lang == 'en' and 'meta' in v:
            d['@' + k] = v['meta']
    json.dump(d, open(p, 'w', encoding='utf8'), ensure_ascii=False, indent=2)
    open(p, 'a', encoding='utf8').write('\n')
