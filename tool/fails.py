#!/usr/bin/env python3
"""Lists the failing tests of a `flutter test` log: python tool/fails.py log.txt [baseline.txt]"""
import re, sys, collections
raw = open(sys.argv[1], 'rb').read()
t = raw.decode('utf-16' if raw[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8', errors='ignore').replace('\r', '')
seen = {}
for l in t.split('\n'):
    m = re.match(r'\d\d:\d\d \+\d+(?: ~\d+)? -\d+: (.*) \[E\]$', l)
    if m:
        seen[m.group(1).replace('%USERPROFILE%/game-classic/', '')] = 1
names = list(seen)
c = collections.Counter(n.split(': ')[0] for n in names)
for k, v in sorted(c.items()):
    print(v, k)
print('total failing:', len(names))
if len(sys.argv) > 2:
    base = {b.replace(' [E]', '') for b in open(sys.argv[2], encoding='utf8').read().split('\n')}
    new = [n for n in names if n not in base]
    print('not in baseline:', len(new))
    for n in new[:200]:
        print('  ', n[:170])
