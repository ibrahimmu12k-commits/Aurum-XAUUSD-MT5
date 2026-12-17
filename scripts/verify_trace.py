"""Compare an Aurum tester trace against same-feed UTC bar opens."""
import argparse
import csv
from pathlib import Path
import numpy as np
from scripts.evidence import SYSTEMS
from research.data import BAR,audit,epoch
from strategies.signals import features

def verify(path,b,model):
    if not 1<=model<=8 or not len(b) or b.t[0]<epoch(2015) or b.t[-1]>=epoch(2025):
        raise ValueError('invalid model or date')
    audit(b)
    f=features(b)
    last=0
    seen=entered=0
    with open(path,encoding='utf-8-sig') as file:
        for r in csv.DictReader(file):
            t=int(r['utc'])
            i=int(b.t.searchsorted(t))
            if t<=last or i>=len(b) or b.t[i]!=t or not f.ready[i] or int(r['model'])!=model:
                raise ValueError(f'invalid trace timestamp or model at {t}')
            last=t
            expected=[f.regime[i],int(f.normal[i]),f.atr[i],f.delta[i],f.efficiency[i],
                      f.ratio[i],f.signals[SYSTEMS[model-1]][i]]
            actual=[float(r[x]) for x in ('regime','normal','atr','delta','eff','ratio','signal')]
            if not np.allclose(expected,actual,atol=1e-9,rtol=0):
                raise ValueError(f'feature mismatch {t} {expected} {actual}')
            if r['decision']=='ready':
                if not actual[-1] or not 0<float(r['lots'])<=5 or not 0<float(r['risk_usd']):
                    raise ValueError(f'invalid entry at {t}')
                entered+=1
            seen+=1
    if not seen: raise ValueError('no decisions to compare')
    return {'decisions':seen,'planned':entered}

def from_csv(path):
    # Reject other years before parsing any OHLC fields.
    with path.open() as f:
        def selected():
            for row in csv.DictReader(f):
                t=int(row['utc'])
                if not epoch(2015)<=t<epoch(2025):
                    raise ValueError('outside development window')
                yield (t,*(float(row[k]) for k in ('open','high','low','close')))
        return np.fromiter(selected(),dtype=BAR).view(np.recarray)

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('trace',type=Path)
    parser.add_argument('bars',type=Path)
    parser.add_argument('model',type=int)
    args=parser.parse_args()
    print(verify(args.trace,from_csv(args.bars),args.model))
