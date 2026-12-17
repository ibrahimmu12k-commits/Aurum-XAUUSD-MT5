import numpy as np
import csv
from datetime import datetime,timezone

def describe(b,q,f):
    rows=[]
    t=b.t
    valid=(b.h>b.l)&((t//86400+3)%7<5)
    hr=t//3600%24
    spread=(q[2][q[3][:-1]]-q[1][q[3][:-1]]) if q else None
    for name,mask in [('00-08',hr<8),('08-13',(hr>=8)&(hr<13)),('13-21',(hr>=13)&(hr<21)),
                      ('21-24',hr>=21),('compression',f.ready&(f.ratio<.5)),
                      ('expansion',f.ready&(f.ratio>2))]:
        m=mask&valid
        if m.any():
            rows.append(dict(bucket=name,n=int(m.sum()),median_range=np.median(b.h[m]-b.l[m]),
                range95=np.quantile(b.h[m]-b.l[m],.95),spread50=np.median(spread[m]) if q else None,
                spread95=np.quantile(spread[m],.95) if q else None,
                ticks50=np.median(np.diff(q[3])[m]) if q else None))
    return rows

def continuation(b,f):
    # Ex-post labels for descriptive reporting only, never passed to strategy.
    rows=[]
    for reg in [-1,0,1,2]:
        k=np.flatnonzero((f.regime==reg)&f.normal&(f.br!=0)&(b.t//3600%24>=8)&(b.t//3600%24<18))
        k=k[k+11<len(b)]
        k=k[(b.t[k+11]-b.t[k]==3300)]
        change=(b.c[k+11]-b.c[k-1])*f.br[k]
        if len(k):
            rows.append(dict(regime=reg,n=len(k),positive_60m=np.mean(change>0),
                             mean_move_ATR=np.mean(change/f.atr[k])))
    return rows

def events(b,q):
    result=[]
    with open('configs/fomc_utc.csv') as file:
        for row in csv.DictReader(file):
            t=int(datetime.strptime(row['utc'],'%Y-%m-%dT%H:%MZ').replace(tzinfo=timezone.utc).timestamp())
            i=b.t.searchsorted(t)
            if i<6 or i+5>=len(b) or b.t[i]!=t or b.t[i+5]-b.t[i-6]!=3300:
                continue
            def stats(a):
                left,right=q[3][a],q[3][a+6]
                return b.h[a:a+6].max()-b.l[a:a+6].min(),np.quantile(q[2][left:right]-q[1][left:right],.95)
            pre,sp0=stats(i-6)
            post,sp1=stats(i)
            result.append(dict(utc=row['utc'],before=pre,after=post,spread95_before=sp0,spread95_after=sp1))
    return result
