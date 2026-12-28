extends "res://art/pigment.gd"
const Yard = preload("res://art/courtyard.gd")
const Duelist = preload("res://art/swordsman.gd")
const Slate = preload("res://art/slate.gd")
const Clock = preload("res://code/tempo.gd")
const Leaves = preload("res://art/drift.gd")
const Foley = preload("res://art/foley.gd")
var fx = Leaves.new()
var sound = Foley.new()
var clock = Clock.new()
var cast := []
var panel
var lab := {"gap":2,"mirror":false,"life":[7,7],"stun":[0,0],"cmd":[1,1]}
var boxes := false
var muted := false
var chinese_ok := false
var help_open := false
var toast := ""
var toast_life := 0.0
var age := 0.0
var end_age := 0.0
var sample_id := 0

func _ready() -> void:
    prepare()
    chinese_ok = cn
    if "--english" in OS.get_cmdline_user_args():
        cn = false
    add_child(Yard.new())
    for i in 2:
        var f := Duelist.new()
        add_child(f)
        cast.append(f)
        f.outfit(i)
    add_child(fx)
    add_child(sound)
    if DisplayServer.get_name() != "headless":
        get_tree().auto_accept_quit = false
    panel = Slate.new()
    add_child(panel)
    refresh()

func max_health(i: int) -> int:
    match clock.world.state.mode:
        2: return 3
        3: return lab.life[i]
    return 7

func refresh() -> void:
    var fighters: Array = clock.world.state.f
    var facing := signi(fighters[1].x - fighters[0].x)
    for i in 2:
        cast[i].pose(fighters[i],facing*(1-2*i),age,clock.phase*0.25,end_age,clock.paused or boxes)
    panel.queue_redraw()

func _process(dt: float) -> void:
    var finish: bool = clock.world.state.finish != "play"
    if not help_open and clock.world.state.mode != 3:
        if not clock.paused:
            age += dt
        if finish:
            end_age += dt
    fx.paint(age,0.0 if help_open or (clock.paused and not finish) else dt)
    toast_life = maxf(0.0,toast_life-dt)
    refresh()

func _physics_process(_delta: float) -> void:
    if not help_open and clock.physics():
        if clock.paused:
            boxes = true
        react()


var down := {}
var seen_keys := {}


func _input(e: InputEvent) -> void:
    if e is InputEventMouseMotion:
        panel.pointer = e.position
        return
    if e is InputEventMouseButton:
        if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
            var id: String = panel.hit_id(e.position)
            if id:
                route(id)
                get_viewport().set_input_as_handled()
        return
    if not e is InputEventKey or e.echo:
        return
    var key: int = e.keycode if e.keycode != 0 else e.physical_keycode
    var bit := motion(key)
    if bit:
        # Ignore shortcuts but allow key-up with a modifier to release a previous press.
        if e.pressed and (e.ctrl_pressed or e.meta_pressed or e.alt_pressed):
            return
        if e.pressed and seen_keys.has(key):
            return
        if e.pressed:
            seen_keys[key] = true
            # A press behind a modal never replaces a released pre-pause hold.
            if not help_open and not clock.paused and clock.world.state.finish == "play":
                down[key] = bit
        else:
            down.erase(key)
            seen_keys.erase(key)
        if not help_open and not clock.paused and not (not e.pressed and bit in down.values()):
            clock.key(0,bit,e.pressed)
        get_viewport().set_input_as_handled()
        return
    if not e.pressed or e.ctrl_pressed or e.meta_pressed or e.alt_pressed:
        return
    var action := ""
    match key:
        KEY_1,KEY_2,KEY_3,KEY_4:
            action = "mode"+str(key-KEY_1)
        KEY_R: action = "again"
        KEY_H: action = "box"
        KEY_B: action = "breakpoint"
        KEY_M: action = "sound"
        KEY_SPACE: action = "pause"
        KEY_N: action = "step"
        KEY_S: action = "save"
        KEY_O: action = "load"
        KEY_TAB: action = "lang"
        KEY_F1, KEY_SLASH, KEY_QUESTION: action = "help"
        KEY_ESCAPE: action = "help" if help_open else "pause"
        KEY_ENTER,KEY_KP_ENTER: action = "enter"
    if action:
        route(action)
        get_viewport().set_input_as_handled()


func motion(key: int) -> int:
    match key:
        KEY_A, KEY_LEFT: return Clock.UP_LEFT
        KEY_D, KEY_RIGHT: return Clock.UP_RIGHT
        KEY_J: return Clock.NEAR
        KEY_K: return Clock.FAR
        KEY_L: return Clock.PARRY
    return 0


func release_stale() -> void:
    # Keys released behind a modal may not keep the fighter walking after it closes.
    var physical := 0
    for v in down.values():
        physical |= v
    clock.held[0] &= physical


func new_round(mode: int) -> void:
    fx.contact = 0.0
    clock.restart(mode)
    down.clear()
    seen_keys.clear()
    help_open = false
    boxes = false
    toast_life = 0.0
    end_age = 0.0
    age = 0.0
    if mode == 3:
        sample_id = 0
        example(0)
    refresh()


func inform(msg: String) -> void:
    toast = msg
    toast_life = 1.35


func route(id: String) -> void:
    if id == "help":
        help_open = not help_open
        if not help_open and not clock.paused:
            release_stale()
        refresh()
        return
    if help_open:
        return
    var mode: int = clock.world.state.mode
    var done: bool = clock.world.state.finish != "play"
    if id.begins_with("mode"):
        new_round(id.right(1).to_int())
        return
    match id:
        "again": new_round(mode)
        "breakpoint":
            if mode == 2 and not help_open:
                new_round(2)
                clock.catch_frame = true
                clock.key(0,Clock.NEAR,true)
                clock.key(0,Clock.NEAR,false)
            else:
                inform(tr2("切换到 3 同归预设后使用","Select 3 for the trade drill"))
        "sound":
            muted = not muted
            if muted:
                sound.hush()
        "lang":
            cn = not cn if chinese_ok else false
            toast_life = 0.0
        "box","last":
            if mode == 3:
                inform(tr2("判定台始终展示命中范围","Lab always shows the boxes"))
            else:
                boxes = not boxes
        "enter":
            if mode == 3:
                evaluate_lab()
            elif done:
                new_round(1 if mode == 0 else mode)
        "pause":
            if mode == 3:
                inform(tr2("判定台每次结算一帧","The lab resolves one frame per edit"))
            elif done:
                boxes = not boxes
            else:
                clock.paused = not clock.paused
                if not clock.paused:
                    toast_life = 0.0
                    release_stale()
        "step":
            if clock.paused and mode != 3 and not done:
                # Take the same release sample as Space. A new modal press never starts an action.
                release_stale()
                if clock.advance():
                    toast_life = 0.0
                    react()
            elif not done:
                inform(tr2("按空格暂停后可单步","Pause with Space to step"))
        "save":
            if done and mode != 3:
                inform(tr2("已到末帧，未覆盖存档","Final frame. Save unchanged"))
            elif clock.paused and mode != 3:
                inform(tr2("已保存快照","Saved") if clock.write() else tr2("保存失败","Could not save"))
            else:
                inform(tr2("先在训练或对练中暂停","Pause a bout to save"))
        "load":
            if clock.read():
                fx.contact = 0.0
                help_open = false
                boxes = true
                end_age = 0.0
                if clock.world.state.finish == "play":
                    inform(tr2("已读档，按 N 单步","Loaded. Press N to step"))
                else:
                    inform(tr2("已读到末帧，按 R 重开","Final frame loaded. Press R to retry"))
            else:
                inform(tr2("没有可用快照","No valid save"))
        _:
            if mode == 3:
                tune(id)
    refresh()


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
        finish_game()
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_node_ready():
        down.clear()
        seen_keys.clear()
        if clock.world.state.mode == 1 and clock.world.state.finish == "play":
            clock.paused = true
        elif not clock.paused and not help_open:
            release_stale()
        refresh()


func tune(id: String) -> void:
    match id:
        "swap": lab.mirror = not lab.mirror
        "gap-": lab.gap = wrapi(lab.gap-1,1,7)
        "gap+": lab.gap = wrapi(lab.gap+1,1,7)
        "cmd0","cmd1","life0","life1","stun0","stun1":
            var i := id.right(1).to_int()
            if id.begins_with("cmd"):
                lab.cmd[i] = (lab.cmd[i] + 1) % 4
            elif id.begins_with("life"):
                lab.life[i] = 10 - lab.life[i]
            else:
                lab.stun[i] = (lab.stun[i]+1) % 3
        "example":
            sample_id = (sample_id+1)%5
            example(sample_id)
            return
    evaluate_lab()


func example(number: int) -> void:
    var examples := [[2,[7,7],[0,0],[1,1]],[2,[3,3],[0,0],[1,1]],
        [2,[7,7],[0,0],[1,3]],[2,[7,7],[0,1],[1,3]],[1,[7,7],[0,0],[2,1]]]
    var a: Array = examples[number]
    lab = {"gap":a[0],"mirror":false,"life":a[1],"stun":a[2],"cmd":a[3]}
    evaluate_lab()


func evaluate_lab() -> void:
    clock.world.probe(lab.gap,lab.mirror,lab.life,lab.stun,lab.cmd)
    clock.paused = true
    end_age = 0.0


func react() -> void:
    var s: Dictionary = clock.world.state
    var touch: Array = s.report.touch
    var clip := ""
    if touch[0] or touch[1]:
        var both: bool = touch[0] > 0 and touch[1] > 0
        var n := 1 if touch[0] else 0
        var guard: bool = s.f[n].guard
        var x := (column(s.f[0].x)+column(s.f[1].x))*0.5 if both else column(s.f[n].x)
        fx.mark(Vector2(x,506),CYAN if guard else HONEY,both)
        clip = "cross" if both else ("parry" if guard else "hit")
    elif s.report.active[0] in [1,2] or s.report.active[1] in [1,2]:
        clip = "swing"
    elif s.f[0].stride or s.f[1].stride:
        clip = "step"
    if clip and not muted:
        sound.play(clip)


var leaving := false

func finish_game(code := 0) -> void:
    if leaving:
        return
    leaving = true
    set_process_input(false)
    set_physics_process(false)
    sound.hush()
    # The mixer uses wall time even during fixed-FPS playback. Keep pumping events while it drains.
    var release_at := Time.get_ticks_msec() + 185
    while Time.get_ticks_msec() < release_at:
        await get_tree().process_frame
    get_tree().quit(code)
