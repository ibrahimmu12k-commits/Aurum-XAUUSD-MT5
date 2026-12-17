"""Independent feed alignment and budget breach reconciliation."""
import csv,gzip,json
from pathlib import Path
import numpy as np
from research.data import history,quotes
from research.run import save

def main():
    a=history()
    a=a[a.h>a.l]
    comparisons=[]
    for year in range(2021,2025):
        b,q,_=quotes(year)
        _,i,j=np.intersect1d(a.t,b.t,assume_unique=True,return_indices=True)
        mid=(q[1][q[3][j+1]-1]+q[2][q[3][j+1]-1])/2
        delta=a.c[i]-mid
        continuous=(np.diff(b.t[j])==300)
        x=np.diff(a.c[i])[continuous]
        y=np.diff(mid)[continuous]
        comparisons.append(dict(year=year,matched=len(i),tick_bars=len(b),
            median_difference=np.median(delta),p95_abs=np.quantile(abs(delta),.95),
            change_corr=np.corrcoef(x,y)[0,1]))
        del b,q
    save('feeds',comparisons)
    c=json.loads(Path('configs/study.json').read_text())
    state={}
    breaches=[]
    with gzip.open('reports/trades.csv.gz','rt') as file:
        for r in csv.DictReader(file):
            key=tuple(r[k] for k in ('model','year','system'))
            cash,peak=state.get(key,(c['capital'],c['capital']))
            if cash<=peak*(1-c['drawdown']):
                raise ValueError('trade after hard stop')
            cash+=float(r['pnl'])
            peak=max(cash,peak)
            state[key]=cash,peak
            if cash<peak*(1-c['drawdown']):
                full_risk=(float(r['distance'])+c['slip']*(2 if key[0]=='fee_stress' else 1))*c['contract']
                full_risk=(full_risk+c['commission']*(2 if key[0]=='fee_stress' else 1))*float(r['lot'])
                breaches.append(dict(model=key[0],year=key[1],system=key[2],time=r['time'],
                    reason=r['reason'],dd=1-cash/peak,over_budget_usd=-float(r['pnl'])-full_risk))
    save('breaches',breaches)
if __name__=='__main__':
    main()
