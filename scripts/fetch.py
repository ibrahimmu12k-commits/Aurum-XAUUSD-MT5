"""Fetch only the audited development partitions. Run from project root."""
from pathlib import Path
import hashlib, subprocess, json
from concurrent.futures import ThreadPoolExecutor

M5 = 'https://www.kaggle.com/api/v1/datasets/download/rescoto/gold-spot-xauusd-5-minute-ohlc-candles'
HF = 'https://huggingface.co/datasets/CarlosSilva1/xauusd-ticks/resolve/d14fc64dc3b0452732e60662d94b500a6bb3d534/'
SHA = 'fc6e4f31e57a27dd3c00e3359ff39c7b11e59a0b5094efddc15fd5c215a4f124'

def check(p,sha):
    with p.open('rb') as f:
        if hashlib.file_digest(f,'sha256').hexdigest()!=sha:
            raise ValueError(f'Unexpected SHA256 for {p}')

def fetch(url,p,sha):
    p.parent.mkdir(exist_ok=True,parents=True)
    if not p.exists():
        part=p.with_suffix('.partial')
        subprocess.run(['curl','-fsSL','--proto','=https','--retry','3','--max-time','120',
                        '-o',str(part),url],check=True)
        check(part,sha)
        part.replace(p)
    check(p,sha)
    print(p,flush=True)

def tick(item):
    name,sha=item
    if name[:9] not in ('year=2021','year=2022','year=2023','year=2024'):
        raise ValueError('out of bounds')
    fetch(HF+name,Path('data/ticks')/Path(name).name,sha)

if __name__=='__main__':
    fetch(M5,Path('data/m5.zip'),SHA)
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(tick,json.loads(Path('configs/ticks.json').read_text()).items()))
