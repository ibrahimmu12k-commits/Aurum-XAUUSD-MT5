"""Run from the checkout root using python -m research.run."""
import csv,json,gzip,io
from pathlib import Path
import numpy as np
from research.data import history,quotes,epoch,audit
from research.market import continuation,describe,events
from strategies.signals import features
from backtests.execution import run
from backtests.evaluate import metrics,bootstrap,select

def save(name,rows):
    if not rows:
        raise ValueError(name)
    def write(file):
        writer=csv.DictWriter(file,fieldnames=rows[0])
        writer.writeheader()
        for row in rows:
            writer.writerow({k:round(float(v),9) if isinstance(v,(float,np.floating)) else v for k,v in row.items()})
    if name=='trades':
        with gzip.GzipFile('reports/trades.csv.gz','wb',mtime=0) as z:
            with io.TextIOWrapper(z,newline='') as file:
                write(file)
    else:
        with open('reports/'+name+'.csv','w',newline='') as file:
            write(file)

def main():
    c=json.loads(Path('configs/study.json').read_text())
    if (c['first'],c['train_end'],c['valid_end'],c['last'])!=(2015,2019,2021,2024):
        raise ValueError('frozen development bounds')
    annual,ledger,quality,sessions,labels,events_table=[],[],[],[],[],[]
    regimes,mc,wf=[],[],[]
    raw=history()
    for feed in ('bars','quotes'):
        for year in range(2015 if feed=='bars' else 2021,2025):
            print(feed,year,flush=True)
            if feed=='bars':
                b=raw[(raw.t>=epoch(year))&(raw.t<epoch(year+1))]
                q=None
                info=dict(ticks=None,rejected=None,equal_ms=None,duplicate_quotes=None,**audit(b))
            else:
                b,q,info=quotes(year)
                events_table.extend(events(b,q))
            f=features(b)
            prefix=dict(feed=feed,year=year)
            quality.append(dict(**prefix,**info,ready=int(f.normal.sum())))
            sessions.extend(dict(**prefix,**r) for r in describe(b,q,f))
            labels.extend(dict(**prefix,**r) for r in continuation(b,f))
            days=np.unique(b.t[b.h>b.l]//86400)
            days=days[(days+3)%7<5]
            for model in (['base','stress'] if not q else ['tick','fee_stress']):
                p=c.copy()
                if model=='stress':
                    for col in ('slip','commission','spread'):
                        p[col]*=p['stress_multiplier']
                if model=='fee_stress':
                    p['slip']*=2
                    p['commission']*=2
                for s in c['systems']:
                    key=dict(model=model,year=year,system=s)
                    trades=run(p,b,q,f,s)
                    ledger.extend(dict(**key,**r) for r in trades)
                    annual.append(dict(**key,**metrics(trades,days,c['capital']),
                                      loss=-sum(min(0,r['pnl']) for r in trades)))
            del b,q,f
    for year in (2022,2023,2024):
        selected=select([r for r in annual if r['model']=='base' and r['year']<year])
        result=next((r for r in annual if r['year']==year and r['model']=='base'
                     and r['system']==selected),dict(n=0,net=0,dd=0))
        wf.append(dict(year=year,selected=selected,n=result['n'],net=result['net'],dd=result['dd']))
    days=np.arange(epoch(2022)//86400,epoch(2025)//86400)
    for model in ['base','stress','tick','fee_stress']:
        for s in c['systems']:
            key=dict(model=model,system=s)
            group=[r for r in ledger if r['model']==model and r['system']==s and r['year']>=2022]
            mc.append(dict(**key,**bootstrap(group,days,c)))
            for reg in (-1,0,1,2):
                subset=[r['pnl'] for r in group if r['regime']==reg]
                regimes.append(dict(**key,regime=reg,n=len(subset),net=sum(subset)))
    for name,rows in dict(annual=annual,trades=ledger,quality=quality,sessions=sessions,
        continuation=labels,fomc=events_table,regimes=regimes,bootstrap=mc,walk_forward=wf).items():
        save(name,rows)
if __name__=='__main__':
    main()
