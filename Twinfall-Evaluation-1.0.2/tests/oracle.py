"""Independent referee for Twinfall. Only consumes the replay output."""
import itertools
import json
from pathlib import Path


def require(condition, message):
    if not condition:
        raise ValueError(message)


def hit(move, distance):
    if move == 1 and distance in (1,2):
        return 1
    if move == 2 and distance in (2,3,4):
        return 2
    return 0


def impact(health, stun, intent, incoming):
    if not incoming:
        return (health, {0: 0, 1: 0, 2: 1}[stun])
    if intent == 3 and stun == 0:
        return (health, 1)
    if incoming == 1:
        return (max(0, health - 3), 2)
    return (max(0, health - 2), 2 if stun == 2 else 1)


def cells(origin, facing, choice):
    # Build the covered cell set from discrete offsets without using Godot rectangles.
    links = {0: (), 1: (1,2), 2: (2,3,4), 3: ()}
    covered = [origin+facing*i for i in links[choice]]
    return [min(covered, default=origin),len(covered)]


def referee(key):
    gap, flip, hp, hq, sp, sq, cp, cq = key
    p = cp if sp == 0 else 0
    q = cq if sq == 0 else 0
    pq, qp = hit(p,gap), hit(q,gap)
    a,b = impact(hp,sp,cp,qp)
    c,d = impact(hq,sq,cq,pq)
    outcome = { (True,True):"play", (False,True):"loss",
                (True,False):"win", (False,False):"draw" }[(a>0,c>0)]
    x = 6-gap//2
    y = x+gap
    if flip:
        x,y = y,x
    direction = (1,-1)[flip]
    both = [cells(x,direction,p), cells(y,-direction,q)]
    return [a,b,c,d,pq,qp,int(bool(qp and sp and cp==3)),
            int(bool(pq and sq and cq==3)),outcome,both]


def verify(data):
    expected = set(itertools.product(range(1,7),range(2),(3,7),(3,7),
                                     range(3),range(3),range(4),range(4)))
    require(len(data["cases"])==len(expected)==6912,"T4 matrix cardinality")
    trades = draws = late = bias = 0
    outcomes = {}
    for row in data["cases"]:
        key = tuple(row[:8])
        require(key in expected, f"T4 unknown or repeated case {key}")
        expected.remove(key)
        truth = referee(key)
        require(row[8:] == truth,f"T4 case {key}, got {row[8:]}, expected {truth}")
        trade = bool(truth[4] and truth[5])
        trades += trade
        draws += truth[8]=="draw"
        late += truth[6]+truth[7]
        bias += bool(trade and truth[2]==0)
        # Exchange the two fighters, including who faces left.
        gap, flip, ha, hb, sa, sb, ca, cb = key
        transposed = (gap,1-flip,hb,ha,sb,sa,cb,ca)
        outcomes[key] = truth
        if transposed in outcomes:
            mate = outcomes[transposed]
            require(mate[:4] == truth[2:4]+truth[0:2] and mate[-1] == truth[-1][::-1],
                    f"T2 identity bias {key}")
    require(not expected and (trades,draws,late,bias)==(56,4,160,12),"T4 counts")
    print(f"Python T4 6912/6912 match, trades={trades} draws={draws} late={late} order_fault={bias}")
    proof = data["extra"]
    require(proof["saves"] == [[k,4,4,2,[[6,2],[7,0]]] for k in range(4)],
            "T5 pre-impact checkpoint mismatch")
    duel = proof["win"]
    require(len(duel)==30,"T6 duel length")
    for frame,rec in enumerate(duel,1):
        expect = min(frame,21)
        player = 3+min(4,(frame+1)//2)
        hp = 7 - 3*sum(frame>=d for d in (11,16,21))
        right = max(0,hp)
        stun = max([0]+[2-(expect-d) for d in (11,16,21) if expect>=d])
        expected_attack = [8,2] if expect in (11,16,21) else [player-1,0] if frame in (1,3,5,7) else [player,0]
        require(rec==[expect,player,9,[7,0,right,stun],[expected_attack,[9,0]],"play" if hp>0 else "win"],
                f"T6 fixed input frame {frame}: {rec}")
    require(data["tests"]=={f"T{i}": True for i in range(1,7)},"incomplete test result")
    print("Python T5 4 boundary checkpoints, T6 30/30 sampled frames, result win at 21")


if __name__ == "__main__":
    import sys
    verify(json.loads(Path(sys.argv[1]).read_text(encoding="utf-8")))
