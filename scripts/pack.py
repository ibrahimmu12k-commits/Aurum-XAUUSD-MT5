"""Assemble a verified local research archive from a clean Git checkout and pinned inputs."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
from scripts.fetch import check,M5,SHA

def git(*args):
    return subprocess.check_output(['git',*args],text=True).strip()

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('wheels',type=Path,help='Directory containing the two locked wheels')
    args=parser.parse_args()
    if git('status','--porcelain','--untracked-files=no'):
        raise RuntimeError('commit tracked changes first')
    check(M5,SHA)
    entries={name:Path(name) for name in git('ls-files').splitlines()}
    manifest=json.loads(Path('configs/ticks.json').read_text())
    for name,sha in manifest.items():
        if name[:9] not in ('year=2021','year=2022','year=2023','year=2024'):
            raise ValueError('outside development partition')
        path=Path('data/ticks')/Path(name).name
        check(path,sha)
        entries[str(path)]=path
    for row in Path('requirements.lock').read_text().splitlines():
        name,sha=row.split(' --hash=sha256:')
        wheel,=args.wheels.glob(name.replace('==','-')+'-*.whl')
        check(wheel,sha)
        entries['wheels/'+wheel.name]=wheel
    dest=Path('dist/Aurum-2.00-offline.zip')
    dest.parent.mkdir(exist_ok=True)
    with ZipFile(dest,'w',ZIP_DEFLATED,compresslevel=1) as archive:
        for name,path in entries.items():
            archive.write(path,'Aurum/'+name)
        archive.writestr('Aurum/REVISION',git('rev-parse','HEAD')+'\n')
    with ZipFile(dest) as archive:
        if archive.testzip() is not None or len(archive.namelist())!=len(entries)+1:
            raise RuntimeError('incomplete archive')
    with dest.open('rb') as file:
        digest=hashlib.file_digest(file,'sha256').hexdigest()
    dest.with_suffix('.zip.sha256').write_text(f'{digest}  {dest.name}\n')
    print(dest,dest.stat().st_size,digest)

if __name__=='__main__':
    main()
