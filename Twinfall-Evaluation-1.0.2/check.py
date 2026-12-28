"""Offline reproduction driver for the Twinfall reference package."""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(ROOT/'tests'))
import oracle
import validate


def run(argv,cwd,timeout=100):
    p = subprocess.run([str(a) for a in argv],cwd=cwd,stdout=subprocess.PIPE,
                       stderr=subprocess.STDOUT,encoding='utf-8',errors='replace',timeout=timeout)
    text = p.stdout.strip()
    # A script parse failure can be printed by Godot even when the process exits with 0.
    if p.returncode or 'ERROR:' in text or 'SCRIPT ERROR' in text or 'FAIL ' in text:
        raise ValueError(f'exit {p.returncode}  {text[-1800:]}')
    return text


def locate():
    path = os.environ.get('GODOT') or shutil.which('godot') or shutil.which('godot4')
    if not path:
        raise ValueError('set GODOT to the absolute Godot 4.5.1 executable')
    path = str(Path(path).expanduser().resolve())
    version = run([path,'--version'],ROOT)
    validate.require(version.startswith('4.5.1.stable.') and 'mono' not in version.lower(),
                     'expected Godot 4.5.1 standard, got '+version)
    print('Godot',version)
    return path


def copy_project(src,dst):
    shutil.copytree(src,dst,ignore=shutil.ignore_patterns('.godot','__pycache__','.DS_Store'))


def launch(engine,path):
    base = [engine,'--headless','--path',path]
    run(base+['--import'],path)
    run(base+['--quit-after','8'],path)
    print('import and start',path.name,'OK')


def replay(engine,root):
    report = root/'snapshot.json'
    if report.exists():
        raise ValueError('require empty test workspace')
    result = run([engine,'--headless','--path',root/'final','--script','res://tests/replay.gd',
                  '--','--report',report],root)
    validate.require(report.exists() and 'combat errors=0' in result,'T4 no complete replay report')
    for line in result.splitlines():
        if not (line.startswith('Godot Engine') or not line.strip()):
            print(line)
    obj = json.loads(report.read_text(encoding='utf-8'))
    oracle.verify(obj)
    return obj


def break_copy(path,old,new):
    body = path.read_text(encoding='utf-8')
    validate.require(body.count(old)==1,'mutation anchor '+old)
    path.write_text(body.replace(old,new),encoding='utf-8')


def should_fail(name,reason,fn):
    try:
        fn()
    except ValueError as e:
        if reason not in str(e):
            raise ValueError('wrong failure for '+name+'  '+str(e)[:600]) from e
        print('correctly rejected',name,'->',reason)
        return
    raise ValueError('undetected mutation '+name)


def broken_test(engine,tmp,title,rel,old,new,wanted):
    path = tmp/title
    path.mkdir()
    copy_project(ROOT/'final',path/'final')
    break_copy(path/'final'/rel,old,new)
    should_fail(title,wanted,lambda: replay(engine,path))


def negative(engine,tmp):
    root = tmp/'edited'
    copy_project(ROOT,root)
    break_copy(root/'TRACE.csv','R3,T3,','R3,,')
    should_fail('trace','R3/T3',lambda:validate.spec(root))
    shutil.copyfile(ROOT/'TRACE.csv',root/'TRACE.csv')
    manifest = root/'SOURCES.csv'
    tag = 'final/code/edge.gd'
    lines = manifest.read_text(encoding='utf-8').splitlines(keepends=True)
    manifest.write_text(''.join(l for l in lines if not l.startswith(tag+',')),encoding='utf-8')
    should_fail('unlisted move table',tag,lambda:run([sys.executable,'-IB','verify_sources.py'],root))
    shutil.copyfile(ROOT/'SOURCES.csv',manifest)
    (root/'starter/art/courtyard.gd').write_text('changed\n',encoding='utf-8')
    should_fail('forged art','digest',lambda:run([sys.executable,'-IB','verify_sources.py'],root))
    shutil.copyfile(ROOT/'starter/art/courtyard.gd',root/'starter/art/courtyard.gd')
    (root/'LICENSES/Godot-LICENSE.txt').unlink()
    should_fail('no engine notice','Godot-LICENSE',lambda:run([sys.executable,'-IB','verify_sources.py'],root))
    broken_test(engine,tmp,'priority','code/edge.gd',
                'var first := check(left, a, ba)',
                'var first := check(left, a, 0 if ab == CUT and right.x == 3 else ba)','T2')
    broken_test(engine,tmp,'blindspot','code/edge.gd','LOW := [0, 1, 2, 0]','LOW := [0, 1, 1, 0]','T1')
    broken_test(engine,tmp,'recover','code/edge.gd','maxi(target.y, SHOCK[incoming])','SHOCK[incoming]','T3')
    broken_test(engine,tmp,'phase','code/tempo.gd','phase = snapshot.phase','phase = 0','T5')
    print('negative controls 8/8')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--package',action='store_true',help='preflight and cold-launch both projects')
    ap.add_argument('--negative',action='store_true',help='also check corrupted disposable copies')
    mode = ap.parse_args()
    if mode.package and mode.negative:
        ap.error('choose either --package or --negative')
    validate.spec(ROOT)
    engine = locate()
    with tempfile.TemporaryDirectory(prefix='twinfall-') as folder:
        tmp = Path(folder)
        for proj in ('starter','final'):
            copy_project(ROOT/proj,tmp/proj)
            launch(engine,tmp/proj)
        baseline = run([engine,'--headless','--path',tmp/'starter','--script',ROOT/'tests/starting_point.gd'],tmp)
        validate.require('actors unchanged=true events=0 fixed step unchanged=true checkpoint empty=true' in baseline,
                         'starter preview has changed')
        print(baseline.splitlines()[-1])
        if not mode.package:
            data = replay(engine,tmp)
            archived = json.loads((ROOT/'proof/results.json').read_text(encoding='utf-8'))
            validate.require(archived==data, 'saved replay differs from this run')
            print('Archived replay matches the complete run')
            if mode.negative:
                negative(engine,tmp)
    print('PASS')


if __name__=='__main__':
    try:
        main()
    except (ValueError, KeyError, OSError, IndexError, TypeError, subprocess.SubprocessError) as e:
        print('FAIL',str(e),file=sys.stderr)
        sys.exit(1)
