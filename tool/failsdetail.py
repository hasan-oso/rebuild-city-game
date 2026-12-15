#!/usr/bin/env python3
import sys,re
raw=open(sys.argv[1],'rb').read()
t=raw.decode('utf-16' if raw[:2] in (b'\xff\xfe',b'\xfe\xff') else 'utf-8',errors='ignore').replace('\r','')
L=t.split('\n'); seen=set(); n=int(sys.argv[2]) if len(sys.argv)>2 else 12
for i,l in enumerate(L):
    if l.endswith('[E]'):
        k=re.sub(r'^\d\d:\d\d \+\d+(?: ~\d+)? -\d+: ','',l)
        if k in seen: continue
        seen.add(k); print(k.replace('%USERPROFILE%/game-classic/','')[:190])
        c=0
        for j in range(1,40):
            if i+j<len(L) and L[i+j].strip() and not re.match(r'\s*\d\d:\d\d',L[i+j]) and 'package:' not in L[i+j]:
                print('    '+L[i+j][:170]); c+=1
                if c>=6: break
        print()
