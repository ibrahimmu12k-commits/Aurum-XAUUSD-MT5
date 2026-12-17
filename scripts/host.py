"""Build the EA source against an offline C++ stand-in for the MQL runtime."""
import datetime as dt
import re
import subprocess
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]

def expand(path):
    def include(m):
        name=m[1].replace('\\','/')
        if name=='<Trade/Trade.mqh>':
            return '// CTrade supplied by platform.hpp'
        target=(path.parent/name.strip('"')).resolve()
        if not target.is_relative_to(ROOT/'src'):
            raise ValueError(target)
        return expand(target)
    body=re.sub(r'^#include (.+)$',include,path.read_text(),flags=re.M)
    body=re.sub(r'^#property .*$', '',body,flags=re.M)
    body=re.sub(r'^input ', '',body,flags=re.M)
    def as_epoch(m):
        stamp=dt.datetime.fromisoformat(m[1].replace('.','-'))
        return str(int(stamp.replace(tzinfo=dt.timezone.utc).timestamp()))+'L'
    return re.sub(r"D'([^']+)'",as_epoch,body)

def build(folder,sanitize=False,vectors=False):
    folder=Path(folder).resolve()
    folder.mkdir(parents=True,exist_ok=True)
    source=folder/'translated.cpp'
    if vectors:
        body=expand(ROOT/'src/AurumCheck.mq5')
        driver='int main(){assert(OnInit()==0); expected[0][0]+=1; assert(OnInit()==INIT_FAILED);}'
    else:
        body=expand(ROOT/'src/Aurum.mq5')
        driver='#include "driver.hpp"'
    source.write_text('#include "platform.hpp"\n'+body+'\n'+driver+'\n')
    flags=['-std=c++17','-Wall','-Wextra','-Werror','-ffp-contract=off']
    flags+=['-O1','-g','-fsanitize=address,undefined','-fno-omit-frame-pointer','-no-pie'] if sanitize else ['-O2']
    out=folder/'host'
    subprocess.run(['g++',*flags,'-I',str(ROOT/'tests/host'),str(source),'-o',str(out)],check=True)
    return out
