extends SceneTree
## Run with Godot 4.5.1. No renderer, network service, Python or user save is required.
const Bout = preload("res://code/round.gd")
const Clock = preload("res://code/tempo.gd")
const Hall = preload("res://scenes/hall.tscn")
var errors := 0
var cases := []
var audit := {}
var graded := {}
var first_fail := ""
var scratch := "user://test-%d-%d.bin" % [OS.get_process_id(),Time.get_ticks_usec()]


func _init() -> void:
    call_deferred("run")


func expect(test: String, condition: bool, reason: String) -> void:
    if condition:
        return
    errors += 1
    graded[test] = false
    if first_fail.is_empty():
        first_fail = test + " " + reason
        printerr("FAIL ",first_fail)


func run() -> void:
    for i in range(1,7):
        graded["T"+str(i)] = true
    boundaries()
    matrix()
    timing()
    persistence()
    control_edges()
    review_cases()
    opponent()
    real_input()
    var argv := OS.get_cmdline_user_args()
    if argv.size() == 2 and argv[0] == "--report":
        var out := FileAccess.open(argv[1],FileAccess.WRITE)
        if out == null:
            printerr("Cannot write requested report")
            quit(2)
            return
        out.store_string(JSON.stringify({"cases":cases,"extra":audit,"tests":graded}))
        out.close()
    if FileAccess.file_exists(scratch):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
    for test in graded:
        print(test," ", "PASS" if graded[test] else "FAIL")
    print("combat errors=",errors)
    quit(0 if errors == 0 else 1)


func boundaries() -> void:
    var w := Bout.new()
    var checks := 0
    for swap in [false,true]:
        for skill in [1,2]:
            for gap in range(1,7):
                var hit: bool = gap in ([1,2] if skill == 1 else [2,3,4])
                var r := w.probe(gap,swap,[7,7],[0,0],[skill,0])
                var box: Array = r.boxes[0]
                var target: int = w.state.f[1].x
                expect("T1", (r.touch[0]>0) == hit, "unexpected reach at gap %d" % gap)
                expect("T1",hit == (box[0] <= target and target < box[0]+box[1]), "box/contact mismatch")
                checks += 1
        w.probe(2,swap,[7,7],[0,0],[1,1])
        expect("T2",stats(w) == [4,2,4,2] and w.state.finish == "play","nonlethal trade")
        w.probe(2,swap,[3,3],[0,0],[1,1])
        expect("T2",stats(w) == [0,2,0,2] and w.state.finish == "draw","double KO")
        var terminal := w.save_state()
        w.step(1,1)
        expect("T2",terminal == w.state,"post-KO updates")
    w.probe(2,false,[7,7],[0,0],[1,3])
    expect("T3",stats(w) == [7,0,7,1],"block contact")
    w.step(0,1)
    expect("T3",w.state.f[1].wind == 0 and w.state.f[1].stun == 0,"attack during stun")
    w.probe(2,false,[7,7],[0,1],[1,3])
    expect("T3",stats(w) == [7,0,4,2] and w.state.report.late[1],"guard one frame late")
    w.probe(3,false,[7,7],[0,2],[2,3])
    expect("T3",stats(w) == [7,0,5,2],"longer stun must survive")
    w.probe(1,false,[7,7],[0,0],[2,3])
    expect("T3",stats(w) == [7,0,7,0],"guarding a miss costs no stun")
    print("range=",checks," trade=4/2:4/2   draw=0/2:0/2   guard=7/1   late=4/2")


func stats(w) -> Array:
    var f: Array = w.state.f
    return [f[0].hp,f[0].stun,f[1].hp,f[1].stun]


func matrix() -> void:
    var w := Bout.new()
    var count := [0,0,0]
    for index in 6912:
        var d := 1 + index % 6
        var reverse := (int(index/6.0) % 2) == 1
        var ha := 3 if int(index/12.0) % 2 == 0 else 7
        var hb := 3 if int(index/24.0) % 2 == 0 else 7
        var sa := int(index/48.0) % 3
        var sb := int(index/144.0) % 3
        var ca := int(index/432.0) % 4
        var cb := int(index/1728.0) % 4
        var r := w.probe(d,reverse,[ha,hb],[sa,sb],[ca,cb])
        if r.touch[0] and r.touch[1]:
            count[0] += 1
        if w.state.finish == "draw":
            count[1] += 1
        if r.late[0] or r.late[1]:
            count[2] += 1
        cases.append([d,int(reverse),ha,hb,sa,sb,ca,cb] + stats(w) + [
            r.touch[0],r.touch[1],int(r.late[0]),int(r.late[1]),w.state.finish,r.boxes])
    expect("T4",cases.size() == 6912 and count == [56,4,160],"matrix totals "+str(count))
    print("matrix=",cases.size()," trades=",count[0]," draws=",count[1]," late=",count[2])


func combat(d: int, a: int, b: int) -> RefCounted:
    var w := Bout.new(1)
    w.state.f[0].x = 4
    w.state.f[1].x = 4+d
    w.step(a,b)
    return w


func timing() -> void:
    for d in range(1,5):
        var w = combat(d,1,2)
        for i in 4:
            w.step(0,0)
        expect("T2",stats(w) == ([7,0,4,1] if d <= 2 else [5,1,7,0]),"start vs active at gap "+str(d))
    var overlap = combat(2,2,0)
    overlap.step(0,1)
    for i in 3:
        overlap.step(0,0)
    expect("T2",stats(overlap) == [4,2,5,1] and overlap.state.f[0].rest == 0 and overlap.state.f[1].rest == 0,"overlap")
    for attack in [1,2]:
        for guard in [0,3]:
            var m = combat(2,attack,0)
            for i in Bout.READY[attack]:
                m.step(0,guard)
            expect("T3",m.state.f[0].rest == (1 if not guard else (4 if attack == 1 else 5)),"rest after hit / block")
            if guard:
                m.step(1,0)
                expect("T3",m.state.f[0].wind == 0,"cannot cancel recovery")
    for hp in [7,3]:
        var z = combat(2,1,0)
        z.state.f[1].hp = hp
        for i in 2:
            z.step(0,0)
        z.step(0,-2)
        expect("T2",z.state.f[1].x == 6 and z.state.f[1].hp == hp-3,"move after contact")
    for entry in [[5,6,-2,-2,6,7],[5,7,-2,-1,5,7],[5,6,-2,-1,5,6],[11,12,-2,-2,11,12]]:
        var w := Bout.new(1)
        w.state.f[0].x = entry[0]
        w.state.f[1].x = entry[1]
        w.step(entry[2],entry[3])
        expect("T6",w.state.f[0].x==entry[4] and w.state.f[1].x==entry[5],"step conflict "+str(entry))
    var v := Clock.new()
    v.restart(2,true)
    v.physics()
    v.key(0,Clock.NEAR,true)
    v.physics()
    v.key(0,Clock.NEAR,false)
    v.physics()
    v.physics()
    v.key(1,Clock.NEAR,true)
    for i in 12:
        v.physics()
    expect("T5",v.world.state.finish=="win","substep ordering")
    v.restart(1,true)
    v.key(0,Clock.PARRY,true)
    v.key(0,Clock.NEAR,true)
    for i in 4:
        v.physics()
    v.key(0,Clock.PARRY,false)
    for i in 8:
        v.physics()
    expect("T5",v.world.state.f[0].wind == 0 and v.hits == [0,0],"stale cut after guard")


func persistence() -> void:
    var count := 0
    var logs := []
    # Before/after the effective frame, during wind-up, in recovery and before a latched attack.
    for beat in [0,1,3,4,5,7,16]:
        for phase in 4:
            var v := Clock.new()
            v.restart(1,true)
            v.world.state.f[0].x = 5
            v.world.state.f[1].x = 7
            v.key(0,Clock.NEAR,true)
            v.key(0,Clock.NEAR,false)
            for j in beat*4+phase:
                v.physics()
            v.paused = true
            var snap := v.freeze()
            if not v.write(scratch):
                expect("T5",false,"save")
                return
            v.paused = false
            var expected := []
            for n in 6:
                for t in (4-phase if n == 0 else 4):
                    v.physics()
                expected.append(v.freeze())
            var restored := Clock.new()
            if not restored.read(scratch,true):
                expect("T5",false,"load")
                return
            restored.key(0,Clock.FAR,true)
            expect("T5",restored.paused and restored.freeze() == snap,"paused copy or phase lost")
            for n in 6:
                expect("T5",restored.advance(),"step was refused")
                expect("T5",restored.freeze() == expected[n],"divergence at "+str([beat,phase,n]))
            if beat == 3:
                logs.append([phase,expected[0].arena.frame,expected[0].arena.f[1].hp,
                    expected[0].arena.f[1].stun,expected[0].arena.report.boxes])
                expect("T5",restored.world.state.f[1].hp == 4,"double spend")
            count += 1
    audit.saves = logs
    print("round trips=",count," resumed frames=",count*6," active checkpoints=",logs.size())


func review_cases() -> void:
    var w := Bout.new()
    for flip in [false,true]:
        w.probe(1,flip,[7,7],[0,0],[2,1])
        expect("T2",w.state.report.active==[2,1] and w.state.report.touch==[0,1] and
            w.state.trail[-1]==["hurt","cut"] and stats(w)==[4,2,7,0],"miss and hit in the same frame")
        w.probe(3,flip,[7,7],[0,0],[2,1])
        expect("T2",w.state.report.touch==[2,0] and w.state.trail[-1]==["lunge","hurt"],"other side hit")
    for gap in [2,4]:
        w.start(Bout.PRACTICE)
        for t in 10:
            if w.distance()==gap:
                break
            w.step(Bout.RIGHT)
        var skill := Bout.CUT if gap==2 else Bout.LUNGE
        w.step(skill)
        for i in Bout.READY[skill]-1:
            w.step(0)
        w.step(Bout.WAIT,Bout.BLOCK)
        expect("T6",w.state.report.commands[1]==Bout.WAIT and not w.state.f[1].guard,"lesson dummy not idle")
        expect("T6",[w.state.f[1].hp,w.state.lesson]==([7,1] if gap==2 else [5,2]),"lesson retry or progress")
    var referee = Bout.Edge
    expect("T3",referee.check(Vector2i(7,2),3,1)==Vector2i(4,2),"direct guard helper bypassed stun")
    expect("T3",referee.check(Vector2i(7,0),3,1)==Vector2i(7,1),"direct guard helper denied valid block")
    print("review cases=trail, dummy, direct guard")


func control_edges() -> void:
    # Save with live held inputs and pending attacks at every substep, on both sides.
    var checks := 0
    for phase in 4:
        for mask in [Clock.UP_LEFT,Clock.UP_RIGHT,Clock.PARRY,Clock.NEAR,Clock.FAR,Clock.MASK]:
            var live := Clock.new()
            live.restart(Bout.DUEL,true)
            for tick in phase:
                live.physics()
            for bit in [1,2,4,8,16]:
                if mask & bit:
                    live.key(0,bit,true)
            live.key(1,Clock.FAR,true)
            live.key(1,Clock.FAR,false)
            live.paused = true
            expect("T5",live.write(scratch),"pending input save")
            var fresh := Clock.new()
            if not fresh.read(scratch,true):
                expect("T5",false,"pending input restore")
                return
            expect("T5",live.freeze() == fresh.freeze(),"held keys or latches lost")
            live.paused = false
            for turn in 8:
                for tick in (4-phase if turn == 0 else 4):
                    live.physics()
                expect("T5",fresh.advance() and live.freeze() == fresh.freeze(),"saved input changed on step")
                if turn == 0:
                    var expected := {1:-1,2:-2,4:1,8:2,16:3,31:3}
                    expect("T5",live.world.state.report.commands == [expected[mask],2],"held gate")
                if turn == 7 and mask in [Clock.NEAR,Clock.FAR]:
                    expect("T5", live.world.state.report.commands[0]==0,"attack autorepeated")
            checks += 1
    var test := Clock.new()
    test.restart(Bout.DUEL,true)
    for bit in [1,2]:
        test.key(0,bit,true)
    expect("T5",test.pick(0)==Bout.WAIT,"opposing directions must cancel")
    for bit in [Clock.FAR,Clock.NEAR]:
        test.key(0,bit,true)
        test.key(0,bit,false)
    expect("T5",test.pick(0)==Bout.CUT,"near beats far and movement")
    for tick in 4:
        test.physics()
    test.key(0,Clock.FAR,true)
    test.key(0,Clock.FAR,false)
    for tick in 36:
        test.physics()
    expect("T5",test.world.ready(test.world.state.f[0]) and test.world.state.f[0].skill==0 and test.hits==[0,0],"busy attack buffered")
    print("held input snapshots=",checks," replay steps=",checks*8," simultaneous keys=OK")


func opponent() -> void:
    var matchplay := Bout.new(Bout.DUEL)
    var moved := false
    var defended := false
    var attacks := {}
    for i in 240:
        var r := matchplay.step(Bout.WAIT)
        moved = moved or matchplay.state.f[1].x!=9
        defended = defended or matchplay.state.f[1].guard
        if r.active[1] in [1,2]:
            attacks[r.active[1]] = true
        if matchplay.state.finish!="play":
            break
    expect("T6",moved and defended and not attacks.is_empty() and matchplay.state.finish=="loss","opponent pressure")
    var final_frame := matchplay.save_state()
    matchplay.step(Bout.CUT)
    expect("T6",final_frame==matchplay.state,"loss changed after KO")
    # Exercise the other attack at a closer distance with an idle defender.
    matchplay.start(Bout.DUEL)
    matchplay.state.f[0].x = 8
    for i in 32:
        var r := matchplay.step(Bout.WAIT)
        if r.active[1] in [1,2]:
            attacks[r.active[1]] = true
    expect("T6",attacks.has(1) and attacks.has(2),"opponent distance choice")
    print("opponent moves=",moved," defends=",defended," attacks=",attacks.size()," idle result=",final_frame.finish," frame=",final_frame.frame)


func press(code: int,down: bool) -> void:
    var k := InputEventKey.new()
    k.keycode = code
    k.pressed = down
    root.push_input(k)


func tap(code: int) -> void:
    press(code,true)
    press(code,false)


func drive(node, ticks: int) -> void:
    for t in ticks:
        node._physics_process(1.0/60)


func fitness(node,hz: int, states: Array) -> Array:
    tap(KEY_2)
    var res := []
    var budget := 0
    var tick := 0
    var log := {0:[KEY_D,true],28:[KEY_D,false],29:[KEY_J,true],30:[KEY_J,false],
        49:[KEY_J,true],50:[KEY_J,false],69:[KEY_J,true],70:[KEY_J,false]}
    for i in 2*hz:
        budget += 60
        while budget >= hz:
            budget -= hz
            if log.has(tick):
                press(log[tick][0],log[tick][1])
            drive(node,1)
            tick += 1
            if tick%4 == 0:
                var state: Dictionary = node.clock.world.state
                states.append(node.clock.freeze())
                res.append([state.frame,state.f[0].x,state.f[1].x,stats(node.clock.world),state.report.boxes,state.finish])
    expect("T6",node.clock.world.state.finish == "win","duel "+str(hz))
    return res


func modal_inputs(g) -> void:
    var count := 0
    for k in [KEY_D,KEY_L]:
        for how in ["pause","focus","reload"]:
            var previous := {}
            for resume in [KEY_N,KEY_SPACE]:
                tap(KEY_2)
                press(k,true)
                drive(g,2)
                if how == "focus":
                    g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
                else:
                    tap(KEY_SPACE)
                var before: Dictionary = g.clock.freeze()
                if how == "reload":
                    expect("T5",g.clock.write(scratch),"modal save")
                if how != "focus":
                    press(k,false)
                    tap(KEY_K)
                    tap(KEY_D)
                # Focus loss may swallow the physical key-up. Supply no replacement event.
                drive(g,7)
                if how == "focus":
                    expect("T5",g.down.is_empty() and g.seen_keys.is_empty(),"focus debounce")
                    g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
                expect("T5",g.clock.paused and before==g.clock.freeze(),"input changed paused state")
                if how == "reload":
                    tap(KEY_R)
                    expect("T5",g.clock.read(scratch) and before==g.clock.freeze(),"modal read")
                tap(resume)
                drive(g,2)
                expect("T5",g.clock.world.state.report.commands[0]==0 and g.clock.world.state.f[0].x==3,"stuck move or guard")
                if previous.is_empty():
                    previous = g.clock.freeze()
                else:
                    expect("T5",previous==g.clock.freeze(),"N versus Space")
                count += 1
    tap(KEY_2)
    press(KEY_D,true)
    tap(KEY_K)
    tap(KEY_SPACE)
    tap(KEY_N)
    expect("T5",g.clock.world.state.f[0].wind==4 and g.clock.held[0]==Clock.UP_RIGHT,"pause lost attack edge or held direction")
    press(KEY_D,false)
    for prop in ["meta_pressed","ctrl_pressed","alt_pressed"]:
        tap(KEY_R)
        var e := InputEventKey.new()
        e.keycode = KEY_J
        e.pressed = true
        e.set(prop,true)
        root.push_input(e)
        expect("T5",g.clock.hits[0]==0,"modifier triggered attack")
        press(KEY_J,true)
        tap(KEY_R)
        tap(KEY_J)
        expect("T6",g.clock.hits[0]==Clock.NEAR,"reset retained key debounce")
    tap(KEY_R)
    var fresh: Dictionary = g.clock.freeze()
    var invalid: Dictionary = fresh.duplicate(true)
    invalid.arena.report={"junk":0}
    expect("T5",not g.clock.restore(invalid) and fresh==g.clock.freeze(),"invalid initial event")
    invalid=fresh.duplicate(true)
    invalid.human_pair=true
    expect("T5",not g.clock.restore(invalid) and fresh==g.clock.freeze(),"solo accepted test player")
    drive(g,4)
    var state: Dictionary = g.clock.freeze()
    for key in ["commands","late","cells","boxes","touch","active"]:
        var bad := state.duplicate(true)
        bad.arena.report[key] = true
        expect("T5",not g.clock.restore(bad) and state==g.clock.freeze(),"corrupt report "+key)
    for other in ["guard","stun","rest"]:
        var bad := state.duplicate(true)
        var p: Dictionary = bad.arena.f[0]
        p.skill = Bout.CUT
        p.wind = 2
        if other=="guard":
            p.guard = true
            p.last = Bout.BLOCK
        else:
            p[other] = 1
        expect("T5",not g.clock.restore(bad) and state==g.clock.freeze(),"wind with "+other)
    for paused in [false,true]:
        tap(KEY_2)
        press(KEY_D,true)
        if paused:
            tap(KEY_SPACE)
        tap(KEY_F1)
        var frozen: Dictionary = g.clock.freeze()
        press(KEY_D,false)
        for k in [KEY_SPACE,KEY_N,KEY_1,KEY_2,KEY_3,KEY_4,KEY_R,KEY_B]:
            tap(k)
            drive(g,4)
            expect("T5",g.help_open and g.clock.paused==paused and g.clock.freeze()==frozen,"help leaked input")
        tap(KEY_ESCAPE)
        if paused:
            tap(KEY_N)
        else:
            drive(g,4)
        expect("T5",not g.help_open and g.clock.world.state.f[0].x==3,"stale D after help")
    print("modal resume runs=",count," modifiers=3 invalid snapshots=11 help routes=16")


func modal_repress(g) -> void:
    # A key re-pressed while the game is frozen is a new input, not the old hold.
    for how in ["focus","menu","pause"]:
        for code in [KEY_D,KEY_L]:
            tap(KEY_2)
            press(code,true)
            if how=="focus":
                g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
                g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
            else:
                tap(KEY_F1 if how=="menu" else KEY_SPACE)
                press(code,false)
            press(code,true)
            tap(KEY_ESCAPE if how=="menu" else KEY_SPACE)
            drive(g,4)
            var accepted: int = g.clock.world.state.report.commands[0]
            print("held again ",how," ",OS.get_keycode_string(code)," command=",accepted)
            expect("T5",accepted==0,"resurrected input "+how)
            press(code,false)
            press(code,true)
            drive(g,4)
            expect("T5",g.clock.world.state.report.commands[0]!=0,"genuine input ignored after "+how)
            press(code,false)
    tap(KEY_2)
    press(KEY_L,true)
    drive(g,4)
    var snap: Dictionary = g.clock.freeze()
    for prop in ["stun","skill"]:
        var invalid := snap.duplicate(true)
        invalid.arena.f[0][prop] = 2
        var admitted: bool = g.clock.valid(invalid)
        print("parry and ",prop," 2 admitted=",admitted)
        expect("T5",not admitted,"invalid parry "+prop)
    var parry := Clock.new()
    parry.restart(Bout.DUEL,true)
    parry.world.state.f[0].x = 5
    parry.world.state.f[1].x = 7
    parry.key(0,Clock.PARRY,true)
    parry.key(1,Clock.NEAR,true)
    for i in 16:
        parry.physics()
    var check := Clock.new()
    expect("T5",parry.world.state.f[0].stun==1 and check.restore(parry.freeze(),true) and check.freeze()==parry.freeze(),"legitimate block rejected")
    press(KEY_L,false)


func real_input() -> void:
    var g = Hall.instantiate()
    root.add_child(g)
    g.set_physics_process(false)
    modal_inputs(g)
    modal_repress(g)
    tap(KEY_1)
    press(KEY_D,true)
    drive(g,12)
    press(KEY_D,false)
    tap(KEY_K)
    drive(g,24)
    press(KEY_D,true)
    drive(g,12)
    press(KEY_D,false)
    tap(KEY_J)
    drive(g,16)
    expect("T6",g.clock.world.state.finish=="lesson","tutorial input")
    var states := [[],[],[]]
    var a := fitness(g,30,states[0])
    var b := fitness(g,60,states[1])
    var c := fitness(g,120,states[2])
    expect("T6",a==b and b==c and states[0]==states[1] and states[1]==states[2],"fixed schedule differs")
    audit.win = b
    for reverse in [false,true]:
        if reverse:
            g.move_child(g.cast[0],g.cast[1].get_index())
        tap(KEY_3)
        tap(KEY_J)
        drive(g,15)
        tap(KEY_SPACE)
        tap(KEY_H)
        expect("T5",g.clock.paused and g.boxes and g.clock.phase==3,"pause or hitboxes")
        tap(KEY_N)
        expect("T2",g.clock.world.state.finish=="draw" and stats(g.clock.world)==[0,2,0,2],"tree order changes KO")
        tap(KEY_R)
        expect("T6",stats(g.clock.world)==[3,0,3,0] and g.clock.world.state.trail.is_empty()
            and g.clock.world.state.frame==0 and g.clock.phase==0 and g.clock.hits==[0,0] and not g.clock.paused,"reset")
    tap(KEY_3)
    tap(KEY_B)
    drive(g,20)
    expect("T5",g.clock.paused and g.clock.phase==0 and g.clock.world.state.frame==3,"demonstration breakpoint")
    expect("T5",g.clock.write(scratch),"save from break")
    var paused: Dictionary = g.clock.freeze()
    tap(KEY_N)
    var duel_end: Dictionary = g.clock.freeze()
    expect("T5",g.clock.read(scratch) and g.clock.freeze()==paused,"restore break")
    tap(KEY_N)
    expect("T5",duel_end == g.clock.freeze() and g.clock.world.state.finish == "draw","repeat last frame")
    print("tutorial=clear  schedule=30/60/120 duel=",b.back()[5],"  node orders=2  breakpoint=3")
    g.free()
