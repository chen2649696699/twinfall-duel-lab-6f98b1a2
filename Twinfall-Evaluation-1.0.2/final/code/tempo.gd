extends RefCounted
## Key edges are collected between logic samples. Combat never observes a render delta.
const Bout = preload("res://code/round.gd")
const UP_LEFT := 1
const UP_RIGHT := 2
const NEAR := 4
const FAR := 8
const PARRY := 16
const MASK := 31
const MAGIC := "TWINFALL/1"
const SLOT := "user://twinfall-frame-v1.bin"

var world = Bout.new()
var phase := 0
var held := [0, 0]
var hits := [0, 0]
var paused := false
var human_pair := false
var catch_frame := false


func restart(mode: int, pair := false) -> void:
    world.start(mode)
    phase = 0
    held = [0, 0]
    hits = [0, 0]
    catch_frame = false
    human_pair = pair
    paused = mode == Bout.WORKSHOP


func key(side: int, bit: int, down: bool) -> void:
    if paused or world.state.finish != "play":
        return
    if down:
        if not (int(held[side]) & bit):
            hits[side] |= bit & (NEAR | FAR)
        held[side] |= bit
    else:
        held[side] &= ~bit


func pick(i: int) -> int:
    var pressed: int = held[i]
    var tapped: int = hits[i]
    if pressed & PARRY:
        return Bout.BLOCK
    if tapped & NEAR:
        return Bout.CUT
    if tapped & FAR:
        return Bout.LUNGE
    match pressed & (UP_LEFT | UP_RIGHT):
        UP_LEFT:
            return Bout.LEFT
        UP_RIGHT:
            return Bout.RIGHT
    return Bout.WAIT


func physics(manual := false) -> bool:
    if (paused and not manual) or world.state.finish != "play" or world.state.mode == Bout.WORKSHOP:
        return false
    phase += 1
    if phase < Bout.TICKS:
        return false
    phase = 0
    world.step(pick(0), pick(1) if human_pair else 99)
    hits = [0, 0]
    if catch_frame and world.state.f[0].wind == 1 and world.state.f[1].wind == 1:
        catch_frame = false
        paused = true
    return true


func advance() -> bool:
    if not paused or world.state.finish != "play" or world.state.mode == Bout.WORKSHOP:
        return false
    for i in range(phase,Bout.TICKS):
        if physics(true):
            return true
    return false


func freeze() -> Dictionary:
    return {"format": MAGIC, "arena": world.save_state(), "phase": phase,
            "held": held.duplicate(), "hits": hits.duplicate(), "human_pair": human_pair, "catch_frame": catch_frame}


func restore(snapshot: Dictionary, allow_pair := false) -> bool:
    if not valid(snapshot) or (snapshot.human_pair and not allow_pair):
        return false
    world.resume_state(snapshot.arena)
    held = snapshot.held.duplicate()
    hits = snapshot.hits.duplicate()
    phase = snapshot.phase
    human_pair = snapshot.human_pair
    catch_frame = snapshot.catch_frame
    paused = true
    return true


func write(slot := SLOT) -> bool:
    if not paused or world.state.mode == Bout.WORKSHOP:
        return false
    var file := FileAccess.open(slot+".tmp", FileAccess.WRITE)
    if file == null:
        return false
    var payload := var_to_bytes(freeze())
    file.store_32(payload.size())
    file.store_buffer(payload)
    file.store_32(hash(payload))
    file.flush()
    var ok := file.get_error() == OK
    file.close()
    if not ok:
        return false
    return DirAccess.rename_absolute(ProjectSettings.globalize_path(slot+".tmp"), ProjectSettings.globalize_path(slot)) == OK


func read(slot := SLOT, allow_pair := false) -> bool:
    if not FileAccess.file_exists(slot):
        return false
    var file := FileAccess.open(slot, FileAccess.READ)
    if not file or file.get_length() < 9 or file.get_length() > 65536:
        return false
    var count := file.get_32()
    if count != file.get_length() - 8:
        return false
    var bytes := file.get_buffer(count)
    if file.get_32() != (hash(bytes) & 0xffffffff):
        return false
    var decoded = bytes_to_var(bytes)
    return typeof(decoded) == TYPE_DICTIONARY and restore(decoded,allow_pair)


func valid(v: Dictionary) -> bool:
    if not v.has_all(["format","phase","held","hits","arena","human_pair","catch_frame"]) or v.format != MAGIC:
        return false
    if typeof(v.phase) != TYPE_INT or v.phase not in range(4) or typeof(v.human_pair) != TYPE_BOOL or typeof(v.catch_frame) != TYPE_BOOL:
        return false
    if not _ints(v.held, 2, MASK) or not _ints(v.hits, 2, NEAR | FAR):
        return false
    for edge in v.hits:
        if edge not in [0, NEAR, FAR, NEAR|FAR]:
            return false
    if typeof(v.arena) != TYPE_DICTIONARY:
        return false
    var s: Dictionary = v.arena
    var model: Dictionary = Bout.new().state
    if not s.has_all(model.keys()):
        return false
    for k in model:
        if typeof(model[k]) != typeof(s[k]):
            return false
    if s.frame < 0 or s.mode not in range(3) or s.finish not in ["play","lesson","win","loss","draw"]:
        return false
    if s.lesson not in range(4) or s.trail.size() != mini(12,s.frame) or s.f.size() != 2:
        return false
    for pair in s.trail:
        if typeof(pair) != TYPE_ARRAY or pair.size() != 2:
            return false
        if typeof(pair[0]) != TYPE_STRING or typeof(pair[1]) != TYPE_STRING:
            return false
    for p in s.f:
        if typeof(p) != TYPE_DICTIONARY or not p.has_all(model.f[0].keys()):
            return false
        for k in model.f[0]:
            if typeof(p[k]) != typeof(model.f[0][k]):
                return false
        if p.hp not in range(8) or p.x not in range(13) or p.old not in range(13):
            return false
        if p.skill not in range(3) or p.stun not in range(3) or p.wind not in range(5) or p.rest not in range(6):
            return false
        if p.stride not in [0,1] or p.contact not in [0,1,2] or p.last not in range(4):
            return false
        if int(p.stun>0)+int(p.rest>0)+int(p.wind>0)>1 or (p.wind>0 and not p.skill):
            return false
        # A valid parry can carry one frame of stun, never a wind-up or recovery.
        if p.guard and (p.wind>0 or p.rest>0 or p.last!=Bout.BLOCK or p.stun>1 or p.skill!=Bout.WAIT):
            return false
    if s.frame == 0 and not s.report.is_empty():
        return false
    if s.frame > 0:
        var r: Dictionary = s.report
        if not r.has_all(["cells","commands","active","touch","late","boxes"]):
            return false
        if not _ints(r.cells, 2, 12) or not _ints(r.active, 2, 3) or not _ints(r.touch,2,2):
            return false
        if not _ints(r.commands,2,3,-2) or typeof(r.late) != TYPE_ARRAY or r.late.size()!=2:
            return false
        if typeof(r.late[0])!=TYPE_BOOL or typeof(r.late[1])!=TYPE_BOOL:
            return false
        if typeof(r.boxes) != TYPE_ARRAY or r.boxes.size() != 2:
            return false
        for b in r.boxes:
            if not _ints(b,2,16,-4) or b[1] not in [0,2,3]:
                return false
    return s.f[0].x != s.f[1].x and _ints(s.contacts,2,2147483647)


static func _ints(a, n: int, high: int, low := 0) -> bool:
    if typeof(a) != TYPE_ARRAY or a.size() != n:
        return false
    for v in a:
        if typeof(v) != TYPE_INT or v > high or v < low:
            return false
    return true
