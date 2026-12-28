extends RefCounted
## Fixed, integer, 15 Hz lesson clock. Four Godot physics ticks per step.
## Input is one edge (attack), one level (walk / guard), or WAIT per side.
const Edge = preload("res://code/edge.gd")
const WAIT := 0
const CUT := 1
const LUNGE := 2
const BLOCK := 3
const LEFT := -1
const RIGHT := -2
const READY := [0, 3, 4]
const REST := [0, 4, 5]
const PRACTICE := 0
const DUEL := 1
const MIRROR := 2
const WORKSHOP := 3
const LAST := 12
const TICKS := 4

var state: Dictionary


func _init(mode := PRACTICE) -> void:
    start(mode)


static func fighter(cell: int, hp: int) -> Dictionary:
    return {"x": cell, "old": cell, "hp": hp, "stun": 0, "wind": 0, "skill": 0,
            "rest": 0, "stride": 0, "guard": false, "contact": 0, "last": 0}


func start(mode: int) -> void:
    var gap := [6, 6, 2, 2]
    var health: int = [7, 7, 3, 7][mode]
    var center := 6 - int(gap[mode] / 2.0)
    state = {
        "mode": mode, "frame": 0, "finish": "play", "lesson": 0, "clock": 0,
        "f": [fighter(center, health), fighter(center + gap[mode], health)],
        "report": {}, "trail": [], "notice": "", "notice_life": 0, "contacts": [0, 0],
    }


func distance() -> int:
    return absi(state.f[1].x - state.f[0].x)


func ready(p: Dictionary) -> bool:
    return p.stun == 0 and p.rest == 0 and p.wind == 0


func bot() -> int:
    var s := state
    if s.mode != DUEL or s.frame < 15:
        return WAIT
    var b: Dictionary = s.f[1]
    if not ready(b):
        return WAIT
    var d := distance()
    var beat: int = (s.frame - 15) % 61
    if d > 4:
        if beat % 4 == 0:
            return LEFT if b.x > s.f[0].x else RIGHT
        return WAIT
    if beat == 8 or beat == 36 or beat == 50:
        return CUT if d < 2 or (d == 2 and beat != 8) else LUNGE
    if beat >= 21 and beat <= 25:
        return BLOCK
    if beat == 29 and d > 1:
        return LEFT if b.x > s.f[0].x else RIGHT
    return WAIT


func action(p: Dictionary, request: int) -> int:
    p.old = p.x
    p.last = 0
    p.guard = false
    p.contact = 0
    var stride: int = p.stride
    p.stride = 0
    if p.stun:
        # Passing a late block lets the referee independently enforce the lockout.
        return BLOCK if request == BLOCK else WAIT
    if p.wind:
        p.wind -= 1
        if p.wind == 0:
            p.rest = REST[p.skill]
            return p.skill
        return WAIT
    if p.rest:
        p.rest -= 1
        if not p.rest:
            p.skill = WAIT
        return WAIT
    match request:
        CUT, LUNGE:
            p.skill = request
            p.wind = READY[request]
        BLOCK:
            return BLOCK
        LEFT, RIGHT:
            if stride == 0:
                return request
    return WAIT


func step(first: int, second := 99) -> Dictionary:
    var s := state
    if s.finish != "play":
        return s.report
    var rival := bot() if second == 99 else second
    if s.mode == PRACTICE:
        rival = WAIT
    elif second == 99 and s.mode == MIRROR:
        rival = CUT if first == CUT and ready(s.f[0]) and ready(s.f[1]) else WAIT
    var input := [first, rival]
    var a: Dictionary = s.f[0]
    var b: Dictionary = s.f[1]
    var prev := [a.x, b.x]
    var previous_hp: int = b.hp
    var was := [[a.stun,a.wind,a.rest], [b.stun,b.wind,b.rest]]
    var intent := [action(a, first), action(b, rival)]
    var options := [maxi(0, intent[0]), maxi(0, intent[1])]
    var hit := Edge.resolve(a.x, b.x, Vector2i(a.hp, a.stun), Vector2i(b.hp, b.stun),
                            options[0], options[1])
    var dest := prev.duplicate()
    var late := [false, false]
    var result := ""
    for j in 2:
        var p: Dictionary = s.f[j]
        var incoming: int = hit.touch[1 - j]
        late[j] = p.stun > 0 and input[j] == BLOCK and incoming > 0
        p.guard = hit.action[j] == BLOCK
        p.last = hit.action[j]
        p.hp = hit.stats[j].x
        p.stun = hit.stats[j].y
        p.contact = incoming
        if incoming > 0:
            s.contacts[1 - j] += 1
            if not p.guard:
                p.wind = 0
                p.rest = 0
                p.skill = WAIT
        elif hit.touch[j] and hit.action[1 - j] != BLOCK:
            p.rest = 1
        elif intent[j] < 0:
            dest[j] = clampi(p.x + (1 if intent[j] == RIGHT else -1), 0, LAST)
    # No pass-through, simultaneous swaps, or double occupation. Contact wins over a step.
    if (dest[1] - dest[0]) * (prev[1] - prev[0]) <= 0 or hit.result != "play":
        dest = prev
    for j in 2:
        if dest[j] != prev[j]:
            s.f[j].x = dest[j]
            s.f[j].stride = 1
    s.frame += 1
    s.notice_life = maxi(0, s.notice_life - 1)
    s.report = {"cells": prev, "commands": input, "active": hit.action,
                "boxes": hit.boxes, "touch": hit.touch, "late": late}
    if hit.touch[0] and hit.touch[1]:
        result = "trade"
    elif late[0] or late[1]:
        result = "late"
    elif hit.touch[0] or hit.touch[1]:
        result = "block" if a.guard or b.guard else ("land" if hit.touch[0] else "hurt")
    elif hit.action[0] == CUT or hit.action[0] == LUNGE:
        result = "short" if absi(prev[1] - prev[0]) > Edge.HIGH[hit.action[0]] else "close"
    s.finish = hit.result
    log_frame(was)
    if s.mode == PRACTICE:
        result = teach(result, prev, hit, previous_hp)
    if result:
        s.notice = result
        s.notice_life = 16
    return s.report


func teach(note: String, prev: Array, hit: Dictionary, previous_hp: int) -> String:
    var s := state
    var gap := absi(prev[1] - prev[0])
    if s.lesson == 0 and distance() == 4 and not hit.touch[0]:
        s.lesson = 1
        return "step"
    if hit.touch[0] and not s.f[1].guard and s.f[0].hp > 0:
        if s.lesson == 1 and gap == 4 and hit.action[0] == LUNGE:
            s.lesson = 2
            return "thrust"
        if s.lesson == 2 and gap <= 2 and hit.action[0] == CUT:
            s.lesson = 3
            s.finish = "lesson"
            return "learned"
        s.f[1].hp = previous_hp
        s.finish = "play"
        return "repeat"
    return note


func save_state() -> Dictionary:
    return state.duplicate(true)


func resume_state(copy: Dictionary) -> void:
    state = copy.duplicate(true)


# Each recorded pair describes the same frame. Drawing never feeds back into combat.
func log_frame(was: Array) -> void:
    var s := state
    var pair: Array = []
    for j in 2:
        var p: Dictionary = s.f[j]
        var tag := "wait"
        if s.report.late[j]:
            tag = "late"
        elif s.report.touch[0] and s.report.touch[1]:
            tag = "trade"
        elif p.guard:
            tag = "block"
        elif p.contact:
            # The lost exchange takes priority over a whiff. report.active keeps the attack.
            tag = "hurt"
        elif p.last == CUT or p.last == LUNGE:
            tag = "cut" if p.last == CUT else "lunge"
        elif was[j][0] > 0:
            tag = "stun"
        elif p.wind:
            tag = "wind"
        elif was[j][2] > 0:
            tag = "rest"
        elif p.old != p.x:
            tag = "step"
        pair.append(tag)
    s.trail.push_back(pair)
    if s.trail.size() > 12:
        s.trail.pop_front()


func probe(gap: int, mirror: bool, life: Array, lock: Array, cmd: Array) -> Dictionary:
    start(WORKSHOP)
    var s := state
    var x := 6 - floori(float(gap) * 0.5)
    var cells := [x + gap, x] if mirror else [x, x + gap]
    for i in 2:
        s.f[i] = fighter(cells[i], life[i])
        s.f[i].stun = lock[i]
        if (cmd[i] == CUT or cmd[i] == LUNGE) and lock[i] == 0:
            s.f[i].skill = cmd[i]
            s.f[i].wind = 1
    var result := step(cmd[0], cmd[1])
    result.commands = cmd.duplicate()
    return result
