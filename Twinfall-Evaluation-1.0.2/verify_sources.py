"""Check package membership, digest and license coverage without any network access."""
import csv
import hashlib
import sys
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parent
MANIFEST = 'SOURCES.csv'
REQUIRED = ('path','kind','creator','source','version','license','notice','sha256')
NOTICES = {'Twinfall-original':'LICENSES/ORIGINAL.md',
           'PSF-and-notices':'LICENSES/CPython-LICENSE.txt',
           'MIT':'LICENSES/Godot-LICENSE.txt',
           'Godot-third-party':'LICENSES/Godot-COPYRIGHT.txt'}


def check(test, note):
    if not test:
        raise ValueError(note)


def verify(root):
    files = {}
    for p in root.rglob('*'):
        rel = p.relative_to(root).as_posix()
        check(not p.is_symlink(),'unexpected link '+rel)
        if p.is_file() and rel != MANIFEST:
            files[rel] = p
    with (root/MANIFEST).open(encoding='utf-8',newline='') as f:
        reader = csv.DictReader(f)
        check(tuple(reader.fieldnames or ())==REQUIRED,'unexpected source fields')
        rows = {}
        for line,row in enumerate(reader,2):
            check(all(row.get(k,'').strip() for k in REQUIRED) and None not in row,'empty source field on row '+str(line))
            name = row['path']
            check(not PurePosixPath(name).is_absolute() and '..' not in name.split('/')
                  and '\\' not in name and name not in rows,'bad or duplicate path '+name)
            rows[name] = row
    check(set(files)==set(rows),'coverage mismatch '+str(sorted(set(files)^set(rows))[:12]))
    for notice in NOTICES.values():
        check(notice in rows and files[notice].stat().st_size>64,'missing license '+notice)
    for name,row in rows.items():
        path = files[name]
        check(row['notice'] in files and NOTICES.get(row['license'])==row['notice'],'license mismatch '+name)
        if name in NOTICES.values():
            check(row['notice']==name,'misfiled notice '+name)
        else:
            check(row['license']=='Twinfall-original','unexpected third-party file '+name)
        check(path.stat().st_size>0,'empty file '+name)
        check(hashlib.sha256(path.read_bytes()).hexdigest()==row['sha256'],'digest mismatch '+name)
    print(f'PASS {len(rows)}/{len(files)} files. SHA-256 and four notice paths verified. SOURCES.csv excluded.')


if __name__=='__main__':
    try:
        verify(ROOT)
    except (ValueError,OSError,csv.Error,TypeError,AttributeError) as e:
        print('FAIL',e,file=sys.stderr)
        sys.exit(1)
