"""Static project and grading checks. Exceptions are reported by check.py."""
import csv
import re
from pathlib import Path, PurePosixPath


def require(ok, msg):
    if not ok:
        raise ValueError(msg)


def member(root, raw):
    raw = str(raw)
    p = PurePosixPath(raw)
    require(raw and not p.is_absolute() and '..' not in p.parts and '\\' not in raw, 'bad path '+raw)
    f = root / p
    require(f.is_file() and f.stat().st_size > 0, 'missing or empty '+str(raw))
    return f


def project(path):
    settings = member(path,'project.godot').read_text(encoding='utf-8')
    match = re.search(r'^run/main_scene="res://([^"]+)"$',settings,re.M)
    require(match,'missing scene entry '+path.name)
    member(path,match[1])
    for source in path.rglob('*'):
        if source.suffix not in ('.tscn','.tres','.gd'):
            continue
        if '.godot' in source.parts:
            continue
        for ref in re.findall(r'["\']res://([^"\']+)["\']',source.read_text(encoding='utf-8')):
            member(path,ref)


def spec(root):
    for needed in ('README.md','REQUIREMENTS.md','ENVIRONMENT.md','AGENT_PLAY.md','TRACE.csv',
                   'verify_sources.py','SOURCES.csv','tests/oracle.py','tests/visitor.gd','tests/starting_point.gd',
                   'final/tests/replay.gd','starter/code/exercise.gd','design/ITERATIONS.md',
                   'design/DEVELOPMENT.md','proof/input.json','proof/results.json','proof/replay.txt','proof/RUNS.md'):
        member(root,needed)
    for name in ('starter','final'):
        project(root/name)
    require(not (root/'starter/tests').exists(),'test material in starter')
    brief = (root/'REQUIREMENTS.md').read_text(encoding='utf-8')
    with (root/'TRACE.csv').open(newline='',encoding='utf-8') as f:
        rows = list(csv.DictReader(f))
    weights = [15,20,15,20,15,15]
    require(len(rows)==6, 'expected six requirement mappings')
    for i,pts in enumerate(weights,1):
        r,t = f'R{i}',f'T{i}'
        row = rows[i-1]
        require(row.get('requirement')==r and row.get('test')==t and '## '+r+'　' in brief,
                f'{r}/{t} mapping missing')
        require(int(row['points'])==pts, f'{t} incorrect weight')
        for key in ('operation','expected','actual','evidence','implementation'):
            require(row.get(key,'').strip(), f'{t} missing {key}')
        for key in ('evidence','implementation'):
            for name in row[key].split('|'):
                member(root,name)
        require(row['actual']==row['expected'],f'{t} recorded result mismatch')
    print('Package OK   starter + final + requirements + environment   R1-T1 ... R6-T6 = 100')
