"""Build non-optimizing MT5 tester input sets from the actual input declarations."""
import re
import sys
from pathlib import Path

CASES={
    '00-flat':(0,0,False,False),
    '05-pullback':(5,0,False,True),
    '06-switch':(6,0,False,True),
    '07-managed':(7,0,False,True),
    '07-tick-aggressive-screen':(7,2,True,True),
    '08-partial-hedging':(8,2,True,True),
}

def render():
    body=Path('src/Aurum/Config.mqh').read_text()
    values=dict(re.findall(r'^input \w+ (\w+)=([^;]+);',body,re.M))
    for name,(model,mode,tick,trace) in CASES.items():
        inputs=dict(values,Model=model,Mode=mode,TickProtection=str(tick).lower(),
                    TraceDecisions=str(trace).lower())
        yield Path('configs/tester',name+'.set'),''.join(f'{k}={v}\n' for k,v in inputs.items())

if __name__=='__main__':
    for path,text in render():
        if '--check' in sys.argv:
            if path.read_text()!=text: raise ValueError(path)
        else:
            path.write_text(text,newline='\r\n')
