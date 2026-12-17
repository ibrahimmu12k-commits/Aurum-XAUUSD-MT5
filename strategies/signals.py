"""All values at row i except timestamp use only completed rows < i."""
from types import SimpleNamespace
import numpy as np
from numpy.lib.stride_tricks import sliding_window_view as window

def features(b):
    n=len(b)
    if n<110:
        raise ValueError("need at least 110 bars")
    t=b.t
    hour=t//3600
    # Only :00 boundaries with 96 uninterrupted predecessor candles.
    k=np.arange(96,n)
    k=k[(t[k]%3600==0)&(t[k]-t[k-96]==28800)]
    stale=np.r_[0,np.cumsum(b.h==b.l)]
    k=k[stale[k]==stale[k-96]]
    h=np.zeros(n)
    v=np.zeros(n)
    ix=k[:,None,None]+np.arange(-96,0).reshape(8,12)
    bodies=b.c[ix[:,:,-1]]-b.o[ix[:,:,0]]
    ranges=b.h[ix].max(2)-b.l[ix].min(2)
    h[k]=(b.c[k-1]-b.o[k-96])/np.maximum(abs(bodies).sum(1),1e-9)
    v[k]=ranges[:,-2:].mean(1)/np.maximum(ranges[:,:6].mean(1),1e-9)
    anchor=np.searchsorted(t,hour*3600)
    efficiency=h[anchor]
    ratio=v[anchor]
    ready=(t[anchor]==hour*3600)&(t-t[anchor]==(np.arange(n)-anchor)*300)&(ratio>0)&(stale[:-1]==stale[anchor])
    trend=np.where(ready&(abs(efficiency)>=.55),np.sign(efficiency),0).astype(int)
    flat=ready&(abs(efficiency)<=.30)
    regime=np.where(flat,2,trend)
    def trailing(x,func,skip):
        out=np.full(n,np.nan)
        out[12+skip:]=func(window(x,12)[:n-12-skip],axis=1)
        return out
    prev=np.r_[b.o[0],b.c[:-1]]
    tr=np.maximum(b.h,prev)-np.minimum(b.l,prev)
    atr=trailing(tr,np.mean,0)
    high=trailing(b.h,np.max,1)
    low=trailing(b.l,np.min,1)
    mean=trailing(b.c,np.mean,1)
    last=prev
    before=np.r_[np.nan,last[:-1]]
    delta=last-np.r_[[np.nan]*3,last[:-3]]
    impulse=np.where(abs(delta)>atr,np.sign(delta),0)
    br=(last>high).astype(int)-(last<low)
    fade=((np.r_[np.nan,b.l[:-1]]<low)&(last>low)&(last<high)).astype(int)-(
           (np.r_[np.nan,b.h[:-1]]>high)&(last<high)&(last>low))
    pb=((before<=mean)&(last>mean)&(trend==1)).astype(int)-(
        (before>=mean)&(last<mean)&(trend==-1))
    sw=np.where(flat,fade,np.where(br==trend,br,pb))
    normal=ready&(ratio>=.5)&(ratio<=2)&(atr>0)&(np.r_[np.nan,(b.h-b.l)[:-1]]<=3*atr)
    eligible=normal&(hour%24>=8)&(hour%24<18)&((t//86400+3)%7<5)
    candidates=dict(clock=(t%3600==0),momentum=impulse,breakout=br,fade=fade*flat,
                    pullback=pb,switch=sw,managed=sw,partial=sw)
    return SimpleNamespace(regime=regime,atr=atr,normal=normal,delta=delta,br=br,
        ratio=ratio,ready=ready,efficiency=efficiency,
        signals={s:np.where(eligible,x,0).astype('i1') for s,x in candidates.items()})
