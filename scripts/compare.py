"""Compare shared EA decisions with independent phase-one output, then run tick simulations."""
import csv
import subprocess
import tempfile
from pathlib import Path
import numpy as np
from scripts.host import build
from scripts.evidence import SYSTEMS
from research.data import quotes,history,epoch
from strategies.signals import features

DEST=Path('reports/integration')

def compare(host,folder,b,feed,year):
    if len(b)==0 or b.t.min()<epoch(2015) or b.t.max()>=epoch(2025):
        raise ValueError('development rows required')
    path=folder/'bars.bin'
    b.tofile(path)
    output=subprocess.check_output([host,'signals',path])
    got=np.frombuffer(output,dtype='<f8').reshape(len(b),15)
    f=features(b)
    ready=f.ready
    expected=np.column_stack([f.signals[s] for s in SYSTEMS])
    wrong=np.argwhere(expected!=got[:,7:])
    if len(wrong):
        for i,j in wrong[:5]:
            print(feed,year,b.t[i],SYSTEMS[j],expected[i,j],got[i],f.atr[i],f.efficiency[i],flush=True)
        raise ValueError(f'{len(wrong)} mismatched signal cells')
    np.testing.assert_array_equal(got[:,0],ready)
    np.testing.assert_array_equal(got[:,1],f.normal)
    expected_values=np.column_stack([f.regime,f.atr,f.efficiency,f.ratio,f.delta])
    error=abs(got[ready,2:7]-expected_values[ready]).max()
    np.testing.assert_allclose(got[ready,2:7],expected_values[ready],rtol=0,atol=1e-10)
    return dict(feed=feed,year=year,bars=len(b),ready=int(ready.sum()),checks=expected.size,
                nonzero=int(np.count_nonzero(expected)),mismatches=len(wrong),max_error=float(error))

def save(file,rows):
    with (DEST/file).open('w',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=rows[0].keys(),lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)

def replay(host,folder,b,q,year):
    ticks=folder/'quotes.bin'
    with ticks.open('wb') as out:
        for i in range(0,len(q[0]),250000):
            block=np.rec.fromarrays([a[i:i+250000] for a in q[:3]])
            block.tofile(out)
    results=[]
    for model,mode,tick,news in [(0,0,0,1),(5,0,0,1),(6,0,0,1),(7,0,0,1),
                                  (7,2,1,1),(8,2,1,1),(7,0,1,1),(7,0,0,0)]:
        trace=folder/'trace.csv' if model==7 and mode==0 and not tick and news else '-'
        args=[host,'replay',folder/'bars.bin',ticks,str(model),str(mode),str(tick),str(news),trace]
        values=subprocess.check_output(args,text=True).strip().split(',')
        if len(values)!=9 or int(values[0])!=len(q[0]):
            raise ValueError(values)
        fields='ticks trades net_usd max_dd max_lots stops targets modifications partials'.split()
        results.append(dict(year=year,model=model,mode=mode,tick=tick,news=news,**dict(zip(fields,values))))
        print(results[-1],flush=True)
        if trace!='-':
            from scripts.verify_trace import verify
            print('decision trace',verify(trace,b,model),flush=True)
    assert results[0]['trades']=='0'
    assert all(results[4][k]==results[6][k] for k in fields)
    return results

def main():
    with tempfile.TemporaryDirectory(dir='.') as name:
        folder=Path(name).resolve()
        host=build(folder)
        rows=[]
        raw=history()
        for year in range(2015,2025):
            b=raw[(raw.t>=epoch(year))&(raw.t<epoch(year+1))]
            rows.append(compare(host,folder,b,'candles',year))
            print(rows[-1],flush=True)
        runs=[]
        for year in range(2021,2025):
            b,q,_=quotes(year)
            rows.append(compare(host,folder,b,'quotes',year))
            print(rows[-1],flush=True)
            if year>=2022:
                runs.extend(replay(host,folder,b,q,year))
            del b,q
        save('parity.csv',rows)
        save('replay.csv',runs)
if __name__=='__main__':
    main()
