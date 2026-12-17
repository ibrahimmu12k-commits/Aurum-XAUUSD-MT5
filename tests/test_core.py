"""Synthetic fixtures test invariants only. They never enter research statistics."""
import csv,gzip,json,unittest
from pathlib import Path
from types import SimpleNamespace
import numpy as np
from research.data import BAR,audit,epoch,quotes
from strategies.signals import features
from backtests.evaluate import metrics,select,bootstrap
from backtests.execution import path,deal,run
from backtests.risk import volume

CFG=json.loads(Path('configs/study.json').read_text())
def candles():
    b=np.recarray(288,dtype=BAR)
    b.t=epoch(2024)+np.arange(288)*300
    b.o=2000.+np.arange(288)*.2
    b.c=b.o+.2
    b.h=b.c+.8
    b.l=b.o-.8
    return b

class DataTest(unittest.TestCase):
    def test_duplicate(self):
        b=candles()
        b.t[1]=b.t[0]
        with self.assertRaises(ValueError): audit(b)
    def test_prices(self):
        for x in [0,float('nan'),4000]:
            b=candles()
            b.l[20]=x
            with self.assertRaises(ValueError): audit(b)
    def test_holdout(self):
        with self.assertRaises(ValueError): quotes(2025)
        self.assertFalse(any('2025' in x for x in json.loads(Path('configs/ticks.json').read_text())))
    def test_h1_alignment(self):
        b=candles()
        f=features(b)
        self.assertFalse(f.ready[95])
        self.assertEqual(f.regime[96],1)
        self.assertEqual(f.efficiency[96],f.efficiency[107])
        b.h[106]+=4
        g=features(b)
        self.assertEqual(f.ratio[107],g.ratio[107])
        self.assertNotEqual(f.ratio[108],g.ratio[108])
    def test_future_mutation(self):
        b=candles()
        f=features(b)
        for key in 'ohlc':
            b[key][145:]+=100
        g=features(b)
        for name in CFG['systems']:
            np.testing.assert_array_equal(f.signals[name][:146],g.signals[name][:146])
        np.testing.assert_array_equal(f.atr[:146],g.atr[:146])
    def test_missing_candle(self):
        b=candles()
        b.t[94:]+=300
        self.assertFalse(features(b).ready[96])
    def test_stale(self):
        b=candles()
        b.h[100]=b.l[100]=b.o[100]=b.c[100]
        f=features(b)
        self.assertTrue(f.ready[100])
        self.assertFalse(f.ready[101])
        self.assertFalse(f.ready[108])

class ExecutionTest(unittest.TestCase):
    def test_risk_and_margin(self):
        for d in [.2,2,5,50,500]:
            lot=volume(CFG,100000,100000,100000,100000,2500,d)
            self.assertLessEqual(lot*((d+.05)*100+7),250)
            self.assertLessEqual(lot*2500*100/30,25000)
            self.assertAlmostEqual(lot*100,round(lot*100))
    def test_stops(self):
        for eq,peak,day,week in [(98000,100000,100000,100000),(96000,100000,96000,100000),
                                 (89999,100000,89999,89999),(100,100,100,100)]:
            self.assertEqual(volume(CFG,eq,peak,day,week,2000,5),0)
    def test_collision(self):
        b=candles()
        b.h[0]=2010
        b.l[0]=1990
        for side in [1,-1]:
            r=path(b,None,0,side,2000,.35,-2,4)
            self.assertEqual((r[0],r[1],r[4]),(-2,'stop',1))
    def test_tick_order_and_gap(self):
        b=candles()
        bid=np.array([2000,2004,1996])
        q=(b.t[0]*1000+np.arange(3),bid,bid+.5,np.array([0,3]))
        self.assertEqual(path(b,q,0,1,2000,0,-2,4)[1],'target')
        self.assertEqual(path(b,q,0,-1,2000,0,-2,4)[0],-4.5)
    def test_round_trip(self):
        b=candles()
        for k in 'ohlc': b[k][:]=2000
        f=SimpleNamespace(atr=np.ones(len(b)),regime=np.ones(len(b)))
        for side in [-1,1]:
            r=deal(CFG,b,None,f,1,'clock',side,1,2000+side*.225)
            self.assertEqual(r['reason'],'timeout')
            self.assertAlmostEqual(r['pnl'],-52)
    def test_spread_and_daily_count(self):
        b=candles()
        f=features(b)
        self.assertEqual(run(dict(CFG,spread=.7),b,None,f,'clock'),[])
        trades=run(CFG,b,None,f,'clock')
        self.assertEqual(len(trades),3)
        self.assertGreater(trades[1]['time']-trades[0]['time'],3600)
    def test_partial(self):
        b=candles()
        f=features(b)
        f.atr[96]=.7
        r=deal(CFG,b,None,f,96,'partial',1,1,b.o[96]+.225)
        self.assertEqual(r['partial'],1)
        self.assertGreater(r['pnl'],0)
    def test_selection(self):
        row=dict(system='example',loss=100,net=-50,ret=-.01,dd=.05,n=110)
        self.assertEqual(select([row]),'flat')
        self.assertEqual(select([dict(row,net=20,ret=.01)]),'example')
    def test_no_trades(self):
        m=metrics([],np.arange(30),100000)
        self.assertEqual(m['dd'],0)
        self.assertIsNone(m['pf'])
        self.assertEqual(bootstrap([],np.arange(30),CFG,10)['lower_net'],0)

class AuditTest(unittest.TestCase):
    def test_mql_guard_static_only(self):
        src=Path('src/Aurum.mq5').read_text()
        self.assertIn('!Laboratory()',src)
        self.assertIn('MQL_TESTER',Path('src/Aurum/Config.mqh').read_text())
        self.assertIn('Model=Flat',Path('src/Aurum/Config.mqh').read_text())
        for p in Path('src/Aurum').glob('*.mqh'):
            t=p.read_text()
            self.assertEqual(t.count('{'),t.count('}'))
            for word in ['WebRequest','OrderSend(','#import']:
                self.assertNotIn(word,t)
    def test_ledger_and_bounds(self):
        from collections import defaultdict
        pnl=defaultdict(list)
        with gzip.open('reports/trades.csv.gz','rt') as file:
            for r in csv.DictReader(file):
                self.assertLess(int(r['time']),epoch(2025))
                self.assertLessEqual(float(r['margin']),.25)
                self.assertLessEqual(float(r['lot']),5)
                self.assertGreater(float(r['lot']),0)
                pnl[r['model'],r['year'],r['system']].append(float(r['pnl']))
        with open('reports/annual.csv') as file:
            for r in csv.DictReader(file):
                amounts=pnl[r['model'],r['year'],r['system']]
                self.assertEqual(len(amounts),int(r['n']))
                self.assertAlmostEqual(sum(amounts),float(r['net']),places=5)
if __name__=='__main__': unittest.main()
