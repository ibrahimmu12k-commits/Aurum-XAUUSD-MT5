"""Post-hoc matched-entry diagnostics, never used by the selector."""
import csv,gzip,json
from pathlib import Path
import numpy as np
from research.data import quotes
from research.run import save
from strategies.signals import features

VARIANTS=['fixed','range_target','weakness','regime','breakeven','trail','half',
          'all_bar','all_tick']

def replay(b,q,f,i,r,c,variant):
    ts,bid,ask,ix=q
    side=int(r['side'])
    entry=(ask if side>0 else bid)[ix[i]]+side*c['slip']
    d=2*f.atr[i]
    reg=int(r['regime'])
    lot=float(r['lot'])
    fee=(c['slip']+c['commission']/c['contract'])/d
    both=variant.startswith('all')
    target=1.25 if reg==2 and (both or variant=='range_target') else 2.
    stop=-1.
    left=1.
    bank=0.
    for j in range(i,len(b)):
        ticks=side*((bid if side==1 else ask)[ix[j]:ix[j+1]]-entry)/d
        x=ticks[0]
        if x<=stop or x>=target:
            return bank+left*(min(x,target)-fee)
        if j-i>=12 or (j>i and b.t[j]-b.t[j-1]>300):
            return bank+left*(x-fee)
        if j>i:
            if (both or variant=='regime') and (not f.normal[j] or f.regime[j]!=reg):
                return bank+left*(x-fee)
            if (both or variant=='weakness') and side*f.delta[j]<-f.atr[j] and x<.5:
                return bank+left*(x-fee)
            if variant=='half' and x>=1 and left==1:
                cut=int(lot/(2*c['step'])+1e-9)*c['step']
                if cut>0 and lot-cut>=c['step']-1e-9:
                    left=1-cut/lot
                    bank=(1-left)*(x-fee)
            if (both or variant=='breakeven') and x>=1:
                stop=max(stop,fee)
            if (both or variant=='trail') and x>=1.5:
                stop=max(stop,x-.75)
        if variant=='all_tick':
            # Amendments on observation k apply from k+1. Never backfill a stop.
            best=np.maximum.accumulate(ticks)
            locks=np.where(best>=1.5,best-.75,np.where(best>=1,fee,-1.))
            barrier=np.maximum(stop,np.r_[-1.,locks[:-1]])
            stop=max(stop,locks[-1])
        else:
            barrier=stop
        hits=np.flatnonzero((ticks<=barrier)|(ticks>=target))
        if len(hits):
            return bank+left*(min(ticks[hits[0]],target)-fee)
    raise ValueError('insufficient exit data')

def main():
    c=json.loads(Path('configs/study.json').read_text())
    with gzip.open('reports/trades.csv.gz','rt') as file:
        trades=[r for r in csv.DictReader(file) if r['system']=='switch' and r['model']=='tick']
    rows=[]
    for year in range(2022,2025):
        b,q,_=quotes(year)
        f=features(b)
        for r in trades:
            if int(r['year'])!=year:
                continue
            i=np.searchsorted(b.t,int(r['time']))
            scores={v:replay(b,q,f,i,r,c,v) for v in VARIANTS}
            baseline=float(r['pnl'])/(float(r['distance'])*float(r['lot'])*c['contract'])
            if abs(scores['fixed']-baseline)>1e-6:
                raise ValueError('entry replay disagrees with full simulation',r,scores,baseline)
            rows.append(dict(time=r['time'],year=year,**scores))
        del q,b,f
    save('paired',rows)
    table=[]
    for v in VARIANTS:
        x=np.array([r[v] for r in rows])
        diff=x-np.array([r['fixed'] for r in rows])
        table.append(dict(variant=v,n=len(rows),mean_R=x.mean(),delta_R=diff.mean(),
                          improved=int(sum(diff>1e-8)),worsened=int(sum(diff< -1e-8)),
                          es05=np.sort(x)[:int(np.ceil(.05*len(x)))].mean()))
    save('exit_comparison',table)

if __name__=='__main__':
    main()
