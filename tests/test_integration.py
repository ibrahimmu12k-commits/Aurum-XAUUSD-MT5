import csv
import re
import tempfile
import unittest
from datetime import datetime,timezone
from pathlib import Path
from scripts.evidence import generate
from scripts.fixture import render as fixture
from scripts.presets import render as presets
from scripts.verify_trace import from_csv,verify
from scripts.host import expand
from research.data import history,epoch
from strategies.signals import features

class IntegrationTests(unittest.TestCase):
    def test_complete_includes(self):
        for name in ('Aurum','AurumCheck'):
            body=expand(Path('src',name+'.mq5'))
            self.assertNotIn('#include',body)
            self.assertNotIn('TODO',body)
            self.assertNotIn('WebRequest',body)
            self.assertEqual(body.count('int OnInit()'),1)
            self.assertEqual(body.count('void OnTick()'),1)
            if name=='AurumCheck': self.assertNotIn('CTrade',body)

    def test_inputs_and_presets(self):
        for path,values in presets():
            self.assertEqual(path.read_text(),values)
            self.assertIn('BlockFOMC=true',values)
            self.assertIn('AggressivePct=0.50',values)

    def test_news_schedule(self):
        with open('configs/fomc_utc.csv') as f:
            expected=[datetime.strptime(r['utc'],'%Y-%m-%dT%H:%MZ').replace(tzinfo=timezone.utc)
                      for r in csv.DictReader(f)]
        code=Path('src/Aurum/News.mqh').read_text()
        self.assertEqual(re.findall(r"D'(.{10} .{5})'",code),[e.strftime('%Y.%m.%d %H:%M') for e in expected])

    def test_priors(self):
        for path,values in generate().items(): self.assertEqual(path.read_text(),values)

    def test_vectors(self):
        self.assertEqual(Path('src/Aurum/Vectors.mqh').read_text(),fixture())

    def test_seal(self):
        b=history()
        self.assertEqual(len(b),1051488)
        self.assertEqual(b.t[-1],epoch(2025)-300)
        with tempfile.TemporaryDirectory(dir='.') as d:
            file=Path(d,'test.csv')
            file.write_text(f"utc,open,high,low,close\n{epoch(2025)},,,,\n")
            with self.assertRaisesRegex(ValueError,'outside development'):
                from_csv(file)

    def test_trace_rejects_drift_and_duplicates(self):
        b=history()
        b=b[(b.t>=epoch(2024)+86400)&(b.t<epoch(2024)+2*86400)]
        f=features(b)
        fields='utc,model,regime,normal,atr,delta,eff,ratio,signal,decision,lots,risk_usd\n'
        i=96
        good=','.join(map(str,[b.t[i],7,f.regime[i],int(f.normal[i]),f.atr[i],f.delta[i],
                        f.efficiency[i],f.ratio[i],f.signals['managed'][i],'no_signal',0,0]))+'\n'
        with tempfile.TemporaryDirectory(dir='.') as d:
            p=Path(d,'trace.csv')
            p.write_text(fields+good)
            self.assertEqual(verify(p,b,7)['decisions'],1)
            for rows in ['',good+good,good.replace(str(f.atr[i]),'0')]:
                p.write_text(fields+rows)
                with self.assertRaises(ValueError):verify(p,b,7)
