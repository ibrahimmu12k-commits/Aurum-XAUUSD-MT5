"""Simulate in signed, liquidatable price offsets relative to the entry fill."""
import numpy as np
from backtests.risk import volume

def path(b,q,j,side,entry,spread,sl,tp):
    if q is None:
        half=spread*.5
        lo=side*((b.l[j] if side>0 else b.h[j])-entry)-half
        hi=side*((b.h[j] if side>0 else b.l[j])-entry)-half
        # Bound excursions by the presumed exit. Unknown sequence is flagged.
        if lo<=sl:
            return sl,'stop',sl,0.,int(hi>=tp),300.
        if hi>=tp:
            return tp,'target',lo,tp,0,300.
        return None,'',lo,hi,0,300.
    ts,bid,ask,ix=q
    a,z=ix[j:j+2]
    offsets=side*((bid if side>0 else ask)[a:z]-entry)
    hit=np.flatnonzero((offsets<=sl)|(offsets>=tp))
    if not len(hit):
        return None,'',offsets.min(),offsets.max(),0,300.
    k=hit[0]
    seen=offsets[:k+1]
    stop=offsets[k]<=sl
    return (offsets[k] if stop else tp,'stop' if stop else 'target',seen.min(),
            seen.max(),0,(ts[a+k]-b.t[j]*1000)/1000)

def deal(c,b,q,f,i,s,side,lot,entry):
    d=2*f.atr[i]
    sl=-d
    managed=s in ('managed','partial')
    reg=f.regime[i]
    tp=(1.25 if managed and reg==2 else 2)*d
    cost=c['commission']/c['contract']+c['slip']
    left=lot
    paid=mae=mfe=0.
    base=b.t[i] if q is None else q[0][q[3][i]]/1000
    for j in range(i,len(b)):
        if q is None:
            now=b.t[j]
            x=side*(b.o[j]-entry)-c['spread']/2
        else:
            ts,bid,ask,ix=q
            now=ts[ix[j]]/1000
            x=side*((bid if side>0 else ask)[ix[j]]-entry)
        mae,mfe=min(mae,x),max(mfe,x)
        both=0
        if x<=sl:
            reason='gap_stop'
            break
        if x>=tp:
            x,reason=tp,'target'
            break
        if j>i and b.t[j]-b.t[j-1]>300:
            reason='gap'
            break
        if b.t[j]-b.t[i]>=3600:
            reason='timeout'
            break
        if managed and j>i:
            if not f.normal[j] or f.regime[j]!=reg:
                reason='regime'
                break
            if side*f.delta[j]<-f.atr[j] and x<.5*d:
                reason='weak'
                break
            if x>=d:
                sl=max(sl,cost)
                if s=='partial' and left==lot:
                    cut=(lot/(2*c['step'])+1e-9)//1*c['step']
                    if cut>=c['step'] and lot-cut>=c['step']-1e-9:
                        paid=cut*(x-cost)
                        left-=cut
            if x>=1.5*d:
                sl=max(sl,x-.75*d)
        hit,reason,lo,hi,both,seconds=path(b,q,j,side,entry,c['spread'],sl,tp)
        mae,mfe=min(mae,lo),max(mfe,hi)
        if hit is not None:
            x=hit
            now=b.t[j]+seconds
            break
    else:
        raise ValueError('open trade at dataset boundary, obtain a complete session')
    pnl=c['contract']*(paid+left*(x-cost))
    return dict(time=int(b.t[i]),side=int(side),regime=int(reg),lot=round(lot,5),entry=entry,
                distance=d,pnl=pnl,mae_R=-mae/d,mfe_R=mfe/d,minutes=(now-base)/60,
                reason=reason,collision=both,partial=int(left<lot),last=j)

def run(c,b,q,f,s):
    cash=peak=c['capital']
    day=week=-1
    block=-1
    trades=[]
    signal=f.signals[s]
    for i in np.flatnonzero(signal):
        if i<=block:
            continue
        t=b.t[i]
        if day!=t//86400:
            day=t//86400
            daily=cash
            count=0
        if week!=(day+3)//7:
            week=(day+3)//7
            weekly=cash
        if count>=c['max_trades']:
            continue
        side=int(signal[i])
        if q is None:
            spread=c['spread']
            px=b.o[i]+side*spread/2
        else:
            ts,bid,ask,ix=q
            k=ix[i]
            if ts[k]-1000*t>1000*c['max_delay']:
                continue
            spread=ask[k]-bid[k]
            px=ask[k] if side>0 else bid[k]
        if spread>min(c['max_spread'],.30*f.atr[i]):
            continue
        entry=px+side*c['slip']
        lot=volume(c,cash,peak,daily,weekly,entry,2*f.atr[i])
        if lot<=0:
            continue
        r=deal(c,b,q,f,i,s,side,lot,entry)
        block=r.pop('last')
        r.update(margin=lot*entry*c['contract']/c['leverage']/cash,spread=spread)
        cash+=r['pnl']
        peak=max(peak,cash)
        trades.append(r)
        count+=1
    return trades
