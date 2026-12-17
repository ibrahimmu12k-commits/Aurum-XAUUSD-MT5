import numpy as np
from itertools import groupby

def div(a,b):
    return a/b if b else None

def metrics(trades,days,capital):
    pnl=np.array([r['pnl'] for r in trades])
    equity=capital+np.r_[0.,pnl.cumsum()]
    dd=max(1-equity/np.maximum.accumulate(equity))
    net=pnl.sum()
    daily=np.zeros(len(days))
    if trades:
        np.add.at(daily,np.searchsorted(days,[r['time']//86400 for r in trades]),pnl)
    ret=daily/(capital+np.r_[0.,daily.cumsum()[:-1]])
    annual=(1+net/capital)**(252/len(days))-1
    mean=lambda k: np.mean([r[k] for r in trades]) if trades else None
    return dict(n=len(trades),net=net,ret=net/capital,pf=div(pnl[pnl>0].sum(),-pnl[pnl<0].sum()),
        dd=dd,sharpe=div(ret.mean()*np.sqrt(252),ret.std()),
        sortino=div(ret.mean()*np.sqrt(252),np.sqrt(np.mean(np.minimum(ret,0)**2))),
        calmar=div(annual,dd),recovery=div(net/capital,dd),expectancy=mean('pnl'),
        win=div((pnl>0).sum(),len(pnl)),es05=np.sort(ret)[:int(np.ceil(.05*len(ret)))].mean(),
        mae_R=mean('mae_R'),mfe_R=mean('mfe_R'),duration_min=mean('minutes'),
        losses=max((len(list(g)) for loss,g in groupby(pnl<0) if loss),default=0),
        margin_peak=max((r['margin'] for r in trades),default=0),
        collisions=sum(r['collision'] for r in trades),parts=sum(r['partial'] for r in trades))

def select(rows):
    eligible={}
    for s in sorted({r['system'] for r in rows}):
        group=[r for r in rows if r['system']==s]
        loss=sum(r['loss'] for r in group)
        net=sum(r['net'] for r in group)
        med=np.median([r['ret'] for r in group])
        dd=max(r['dd'] for r in group)
        if net>.1*loss and med>0 and dd<.10 and sum(r['n'] for r in group)>=100:
            eligible[s]=med-dd
    return max(eligible,key=eligible.get,default='flat')

def bootstrap(trades,days,c,paths=10000):
    # Calendar-week sums with zero-trade weeks included. Fixed-capital stress proxy.
    weeks=np.unique((days+3)//7)
    weekly=np.zeros(len(weeks))
    for r in trades:
        weekly[np.searchsorted(weeks,(r['time']//86400+3)//7)]+=r['pnl']/c['capital']
    rng=np.random.default_rng(c['seed'])
    curves=np.cumsum(rng.choice(weekly,(paths,len(weeks))),axis=1)
    high=np.maximum.accumulate(np.maximum(curves,0),axis=1)
    dd=np.max((high-curves)/(1+high),axis=1)
    return dict(weeks=len(weeks),paths=paths,net=sum(weekly)*c['capital'],
        lower_net=np.quantile(curves[:,-1],.05/len(c['systems']))*c['capital'],
        p_dd10=np.mean(dd>=.10),p_loss50=np.mean(curves.min(1)<=-.50),dd95=np.quantile(dd,.95))
