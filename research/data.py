"""UTC epoch seconds for bars, milliseconds for quote timestamps."""
import json
from pathlib import Path
import zipfile
import numpy as np
from scripts.fetch import check,SHA

BAR=np.dtype([(x,'i8' if x=='t' else 'f8') for x in 'tohlc'])
def audit(b):
    diff=np.diff(b.t)
    if not (np.all(diff>0) and np.all(b.t%300==0)):
        raise ValueError('duplicate, off-grid or reversed bars')
    if (not np.isfinite([b.o,b.h,b.l,b.c]).all() or (b.l<=0).any()
        or (b.l>np.minimum(b.o,b.c)).any() or (b.h<np.maximum(b.o,b.c)).any()):
        raise ValueError('bad OHLC')
    return dict(bars=len(b),gaps=int(sum(diff>300)),skipped_slots=int((diff//300-1).sum()),
                same_day_gaps=int(((diff>300)&(b.t[1:]//86400==b.t[:-1]//86400)).sum()),
                zero_range=int(sum(b.h==b.l)),largest_gap_min=int(max(diff)//60))

def history():
    path=Path('data/m5.zip')
    check(path,SHA)
    with zipfile.ZipFile(path) as z:
        with z.open('Gold-Spot-XAUUSD-5-Minute-OHLC-Candles.csv') as f:
            # Date prefix only for exclusion. No parsing of sealed prices.
            lines=(line for line in f if b'2015-'<=line[:5]<b'2025-')
            a=np.loadtxt(lines,dtype=[('ts','S19')]+BAR.descr[1:],delimiter=',',
                         usecols=(0,4,5,6,7))[::-1]
    b=np.recarray(len(a),dtype=BAR)
    b.t=a['ts'].astype('datetime64[s]').astype('i8')
    for k in 'ohlc':
        b[k]=a[k]
    audit(b)
    return b

def quotes(year):
    import pyarrow.parquet as pq
    if not 2021<=year<=2024:
        raise ValueError('sealed or unavailable year')
    files=[]
    for name,sha in json.loads(Path('configs/ticks.json').read_text()).items():
        if name.startswith(f'year={year}/'):
            path=Path('data/ticks')/Path(name).name
            check(path,sha)
            files.append(pq.ParquetFile(path))
    n=sum(f.metadata.num_rows for f in files)
    ts=np.empty(n,'i8')
    bid=np.empty(n)
    ask=np.empty(n)
    j=0
    for f in files:
        for batch in f.iter_batches(columns=['timestamp','bid_price','ask_price']):
            end=j+len(batch)
            for i,target in enumerate((ts,bid,ask)):
                col=batch.column(i)
                if col.null_count:
                    raise ValueError('null quote')
                target[j:end]=col.to_numpy().view('i8') if i==0 else col.to_numpy()
            j=end
    if ts[0]<epoch(year)*1000 or ts[-1]>=epoch(year+1)*1000 or (ts[1:]<ts[:-1]).any():
        raise ValueError('invalid quote chronology')
    valid=(ask>bid)&(bid>0)&np.isfinite(ask)
    rejected=n-int(valid.sum())
    if rejected:
        ts,bid,ask=ts[valid],bid[valid],ask[valid]
    same=ts[1:]==ts[:-1]
    info=dict(ticks=n,rejected=rejected,equal_ms=int(same.sum()),
              duplicate_quotes=int((same&(bid[1:]==bid[:-1])&(ask[1:]==ask[:-1])).sum()))
    bucket=ts//300000
    idx=np.r_[0,np.flatnonzero(bucket[1:]!=bucket[:-1])+1,len(ts)]
    b=np.recarray(len(idx)-1,dtype=BAR)
    b.t=bucket[idx[:-1]]*300
    b.o=bid[idx[:-1]]
    b.c=bid[idx[1:]-1]
    b.h=np.maximum.reduceat(bid,idx[:-1])
    b.l=np.minimum.reduceat(bid,idx[:-1])
    info.update(audit(b))
    return b,(ts,bid,ask,idx),info

def epoch(year):
    return int(np.datetime64(f'{year}-01-01','s').astype('i8'))
