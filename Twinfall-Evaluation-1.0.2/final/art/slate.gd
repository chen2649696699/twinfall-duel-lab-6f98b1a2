extends "res://art/pigment.gd"
## All hit regions use the same design-space coordinates as the printed legends.
var host_game
var regions: Array = []
var pointer := Vector2(-1,-1)
var s: Dictionary
var stop := false
var ended := false
var mode := 0
var gap := 0


func _ready() -> void:
    host_game = get_parent()


func hit_id(p: Vector2) -> String:
    for i in range(regions.size()-1,-1,-1):
        if regions[i][1].has_point(p):
            return regions[i][0]
    return ""


func region(id: String, rect: Rect2) -> bool:
    regions.append([id,rect])
    return rect.has_point(pointer)


func _draw() -> void:
    regions.clear()
    s = host_game.clock.world.state
    gap = host_game.clock.world.distance()
    mode = s.mode
    stop = host_game.clock.paused
    ended = s.finish != "play"
    status_bar()
    if host_game.boxes or mode == 3:
        volumes()
    ruler()
    if mode == 3:
        laboratory()
    elif ended:
        result()
    elif stop:
        pause_bar()
    else:
        objective()
    controls()
    if host_game.toast_life > 0:
        strip(800,678,528,42,Color("161722f6"))
        label(800,686,host_game.toast,21,HONEY,4,1,494)
    if host_game.help_open:
        controls_sheet()


func strip(cx: float,cy: float,w: float,h: float,fill: Color) -> void:
    var l := cx-w*0.5
    var t := cy-h*0.5
    poly([l-6,t+5,l+11,t-1,l+w-12,t+1,l+w+4,t+6,l+w-3,t+h*0.44,l+w+3,t+h-4,
        l+w-8,t+h,l+19,t+h-1,l+4,t+h+2,l,t+h-6,l+4,t+h*0.4],fill)


func status_bar() -> void:
    # The roof and hand-painted red stamp frame the inset title.
    box(0,0,1600,5,Color("79302c"))
    for i in 2:
        var a: Dictionary = s.f[i]
        var ally := i == 0
        var color := CYAN if ally else RUST
        var x := 53.0 if ally else 1547.0
        var side := 1 if ally else -1
        var anchor := 0 if ally else 2
        var name_text := tr2("青岚","QINGLAN") if ally else tr2("赤枫","CHIFENG")
        var id := tr2("我方","P1") if ally else (tr2("对手","CPU") if mode == 1 else tr2("陪练","P2"))
        var cap: int = host_game.max_health(i)
        var w := 490.0 / cap
        var from_x := x if ally else x - 490.0
        label(x,47,name_text,29,RICE,1,anchor,128)
        var offset := 83 if cn else 145
        label(x+side*offset,45,id,17,color,4,anchor)
        var tag := condition(a)
        label(x+side*305,44,tag,19,MIST,0,1,151)
        label(x+side*490,46,str(a.hp)+" / "+str(cap),24,color,3,2-anchor,97)
        box(from_x-2,60,494,25,Color("352b30"))
        for j in cap:
            var cur := from_x + (j if ally else cap-j-1)*w
            var k := color if j < a.hp else Color("452f38")
            poly([cur+4,62,cur+w-1,62,cur+w-5,82,cur,82],k)
            ln(cur+4,64,cur+w-3,64,Color(RICE,0.62 if j < a.hp else 0.06),2)
        label(x,112,tr2("硬直 ","STUN ") + str(a.stun),18,MIST,0,anchor)
        var spacing := tr2("起手 ","WIND ") + str(a.wind) + tr2("   收招 ","   REST ") + str(a.rest)
        label(x+side*100,112,spacing,18,Color("b9b1ad"),0,anchor)
        if mode == 1 and not ally and a.wind > 0:
            var alert_text := tr2("近斩将至","CUT COMING") if a.skill == 1 else tr2("长刺将至","THRUST COMING")
            label(1090,112,alert_text,20,HONEY,4,0,170)
    label(800,38,"T W I N F A L L",17,HONEY,3,1)
    label(800,78,tr2("两把木刀同时落下","THE FALL OF TWO BLADES"),34,RICE,1,1,360)
    diamond(598,56,10,SCARLET)
    diamond(598,56,5,HONEY)
    diamond(1002,56,10,SCARLET)
    diamond(1002,56,5,HONEY)
    var now := tr2("第 %04d 帧","FRAME %04d") % s.frame
    label(800,112,now,18,MIST,0,1,284)
    ln(638,104,705,104,Color("77504a"),1.4)
    ln(895,104,962,104,Color("77504a"),1.4)


func condition(p: Dictionary) -> String:
    if p.hp == 0:
        return tr2("倒地","DOWN")
    if p.guard:
        return tr2("格挡","GUARD")
    if p.last == 1:
        return tr2("近斩","CUT")
    if p.last == 2:
        return tr2("长刺","THRUST")
    if p.stun:
        return tr2("受击","STRUCK")
    if p.wind:
        return tr2("近斩蓄力","WIND CUT") if p.skill == 1 else tr2("长刺蓄力","WIND THRUST")
    if p.rest:
        return tr2("收招","RECOVERY")
    if p.stride:
        return tr2("移步","STEP")
    return tr2("持刀","READY")


func ruler() -> void:
    var left := column(0)
    var right := column(12)
    box(0,683,1600,56,Color("150f1bd4"))
    ln(left,703,right,703,Color("e6a46070"),2)
    for i in 13:
        var x := column(i)
        var team := 0 if i == s.f[0].x else (1 if i == s.f[1].x else -1)
        if team >= 0:
            var color := CYAN if team == 0 else RUST
            poly([x-9,694,x+9,694,x,686],color)
            diamond(x,703,8,color)
            label(x,731,str(i),18,color,3,1)
        else:
            ln(x,698,x,708,MIST,2)
            label(x,731,str(i),16,MIST,3,1)
    var a := column(s.f[0].x)
    var b := column(s.f[1].x)
    ln(a,703,b,703,HONEY,3)
    var length_text := str(gap) + tr2(" 格"," CELLS")
    label(68,716,length_text,22,HONEY,4,1,109)
    var reach := tr2("远距","FAR") if gap > 6 else tr2("够不到","OUT")
    if gap == 2:
        reach = tr2("两招皆可","BOTH")
    elif gap == 1:
        reach = tr2("近斩","CUT")
    elif gap <= 4:
        reach = tr2("长刺","THRUST")
    label(1522,716,reach,19,HONEY,4,1,130)


func volumes() -> void:
    for j in 2:
        var color := CYAN if not j else RUST
        var p: Dictionary = s.f[j]
        var x := column(p.x if s.report.is_empty() else s.report.cells[j])
        draw_rect(Rect2(x-25,419,50,249),Color(color,0.14))
        draw_rect(Rect2(x-25,419,50,249),Color(color,0.88),false,2)
    if s.report.is_empty():
        return
    for j in 2:
        var color := CYAN if not j else RUST
        var area: Array = s.report.boxes[j]
        if area[1] > 0:
            var attack_area := Rect2(column(area[0]) - CELL*0.5,468+60*j,area[1]*CELL,56)
            draw_rect(attack_area,Color(color,0.34))
            draw_rect(attack_area,color,false,3)
            var a := str(area[0])
            var b := str(area[0]+area[1]-1)
            var word := tr2("有效格 ","ACTIVE ") + a + "–" + b
            var cx := clampf(attack_area.get_center().x,109,1491)
            box(cx-83,attack_area.position.y+10,166,37,NIGHT)
            label(cx,attack_area.position.y+36,word,21,color,4,1)


func objective() -> void:
    var lead := ""
    var tip := ""
    if mode == 0:
        lead = tr2("步法修习","DISTANCE DRILL") + "   %d / 3" % (s.lesson+1)
        match s.lesson:
            0:
                tip = tr2("按 D 往前走，和赤枫相距 4 格","Move right with D until the gap is 4") if gap > 4 else tr2("按 A 后退到 4 格","Back up with A to a 4-cell gap")
            1:
                tip = tr2("相距 4 格，按 K 长刺","At 4 cells press K to thrust") if gap == 4 else tr2("回到 4 格，再按 K 长刺","Return to a 4-cell gap, then press K")
            _:
                tip = tr2("贴近到 1 或 2 格，按 J 近斩","Close to 1 or 2 cells, then press J")
    elif mode == 1:
        lead = tr2("山馆对练","SPARRING")
        tip = tr2("看对手起手，按住 L 挡住再反击","Watch the wind-up, hold L to block and counter")
    else:
        lead = tr2("同归预设","DOUBLE KNOCKOUT")
        tip = tr2("J 同时近斩    B 演示并停在落刀前","J for dual cuts. B pauses before contact")
    strip(800,213,770,53,Color("1b1825ed"))
    label(441,221,lead,20,HONEY,4,0,225)
    ln(677,198,677,228,Color("b9785d"),1)
    label(924,221,tip,23,RICE,4,1,461)
    if mode == 2 and not host_game.clock.catch_frame:
        button("breakpoint",tr2("B  停在落刀前","B  Break before hit"),684,262,232,46,true,19)
    if s.notice_life > 0 and mode != 2:
        var note := message(s.notice)
        if note:
            strip(800,297,388,48,Color("2a1621ed"))
            label(800,306,note,24,HONEY,1,1,363)


func message(key: String) -> String:
    match key:
        "step": return tr2("距离正好","Perfect distance") if gap == 4 else ""
        "thrust": return tr2("长刺命中","Thrust landed")
        "learned": return tr2("完成修习","Drill clear")
        "repeat":
            if mode == 0 and s.lesson == 1:
                return tr2("请在 4 格用长刺","Use K at 4 cells")
            if mode == 0 and s.lesson == 2:
                return tr2("请在 1 或 2 格用近斩","Use J at 1 or 2 cells")
            return tr2("再看目标距离","Check the target distance")
        "trade": return tr2("同帧互击","Same-frame trade")
        "late": return tr2("挡晚了","Too late to guard")
        "block": return tr2("挡住了","Guarded")
        "land": return tr2("命中","Hit")
        "hurt": return tr2("受击","Struck")
        "short": return tr2("距离太远","Out of reach")
        "close":
            if mode == 0 and s.lesson == 1:
                return tr2("贴身刺不到，相距 4 格再试","Thrust missed. Try K at 4") if gap != 4 else ""
            return tr2("贴得太近，改用近斩","Too close. Try J")
    return ""


func button(id: String, caption: String, x: float,y: float,w: float,h: float, chosen := false,sz := 20) -> void:
    var focus := region(id,Rect2(x,y,w,h))
    var color := HONEY if chosen else (RICE if focus else MIST)
    box(x,y,w,h,Color("ffcb76") if chosen else (Color("53343d") if focus else Color("292330")))
    if not chosen:
        ln(x,y+h,x+w,y+h,Color("75514a"),2)
    label(x+w/2.0,y+h/2.0+0.36*sz,caption,sz,NIGHT if chosen else color,4 if chosen or focus else 0,1,w-13)


func controls() -> void:
    box(0,739,1600,161,NIGHT)
    ln(0,739,1600,739,Color("a05b40"),2)
    var words := [tr2("步法修习","Drill"), tr2("山馆对练","Spar"),tr2("同归预设","Trade"),tr2("判定台","Lab")]
    for i in 4:
        button("mode"+str(i), str(i+1)+"   "+words[i], 48+i*166,761,156,52,mode==i,22)
    button("again",tr2("R  重来","R  Retry"),761,761,123,52,false)
    button("pause", tr2("单帧模式","One frame") if mode == 3 else (tr2("空格  继续","Space  Play") if stop and not ended else (tr2("空格  末帧","Space  End") if ended else tr2("空格  暂停","Space  Hold"))),895,761,155,52,stop and not ended and mode != 3)
    button("box",tr2("H  判定框","H  Boxes"),1062,761,142,52,host_game.boxes)
    button("help",tr2("?  操作说明","?  Help"),1215,761,143,52,host_game.help_open)
    button("sound",tr2("静音","Muted") if host_game.muted else tr2("音效","Audio"),1369,761,83,52,not host_game.muted,18)
    button("lang","EN" if cn else ("中文" if host_game.chinese_ok else "EN"),1462,761,90,52,false,18)
    if mode == 3:
        label(49,866,tr2("点击上方选项改变参数，按回车重新结算。换边后青岚仍为我方。","Click a setting. Enter resolves again. Qinglan stays P1 after a swap."),22,RICE,0,0,875)
        ln(940,838,940,884,Color("5a4142"),1.5)
        label(1030,866,tr2("本次末帧","Last frame"),19,HONEY,4,1,131)
        track(1160,829,392)
        return
    var actions := [tr2("A  D    左右移步","A  D    Move"),tr2("J    近斩   1–2 格","J    Cut   1–2"),tr2("K    长刺   2–4 格","K    Thrust   2–4"),tr2("L    按住格挡","L    Hold guard")]
    var pos := [63,345,627,914]
    for i in 4:
        label(pos[i],866,actions[i],22,RICE,4,0,268)
        ln(pos[i]+245,842,pos[i]+245,875,Color("5a4142"),1.5)
    var text := tr2("暂停后可逐帧和存读档","Pause for steps and saves")
    if stop:
        text = tr2("N 单步     S 存档     O 读档","N Step   S Save   O Load")
    if ended:
        text = tr2("回车  去对练","Enter    Spar") if mode == 0 else tr2("回车  再来","Enter    Retry")
    label(1350,866,text,20,HONEY,0,1,352)


func track_color(key: String) -> Color:
    match key:
        "wind": return Color("5a9fc0")
        "cut","lunge": return HONEY
        "block": return CYAN
        "late","hurt": return RUST
        "trade": return Color("ffdf9a")
        "rest": return Color("91618e")
        "stun": return Color("d94637")
        "step": return Color("628588")
    return Color("464051")


func symbol(tag: String) -> String:
    match tag:
        "wind": return tr2("起","W")
        "cut": return tr2("斩","J")
        "lunge": return tr2("刺","K")
        "block": return tr2("挡","G")
        "late": return tr2("迟","!")
        "trade": return tr2("互","X")
        "hurt": return tr2("伤","H")
        "stun": return tr2("硬","S")
        "step": return tr2("移","M")
        "rest": return tr2("收","R")
    return "·"


func track(x: float, y: float, width: float) -> void:
    var w := width/12.0
    for row in 2:
        label(x-22,y+row*33+22,"P"+str(row+1),18,CYAN if row == 0 else RUST,3,2)
    for i in 12:
        var idx: int = s.trail.size()-12+i
        for j in 2:
            var tag: String = s.trail[idx][j] if idx >= 0 else ""
            var k := track_color(tag) if tag else Color("312c38")
            var u := x+i*w
            var v := y+j*33
            box(u,v,w-4,29,k)
            var ink := RICE if tag in ["wait","rest","stun"] else NIGHT
            if tag:
                label(u+0.5*w-2,v+21,symbol(tag),17,ink,4,1)
    var last := x + width - w*0.5 - 2.0
    poly([last-5,y-8,last+5,y-8,last,y-2],HONEY)


func pause_bar() -> void:
    strip(800,260,1156,155,Color("141420f6"))
    label(259,222,tr2("停帧","PAUSED"),27,HONEY,1)
    label(258,257,tr2("最近 12 帧","Last 12 frames"),17,MIST)
    label(258,304,"F %04d   +%d/4" % [s.frame,host_game.clock.phase],18,RICE,3)
    track(480,212,460)
    var guide := tr2("上排青岚   下排赤枫   右端为当前帧","P1 above P2  ·  Latest on right")
    if mode == 2 and s.f[0].wind == 1 and s.f[1].wind == 1:
        guide = tr2("下一帧双刀落下。S 存档，N 单步","Impact next. S to save, N to step")
    label(704,307,guide,18,MIST,0,1,458)
    button("step",tr2("N  单步","N  Step"),962,207,174,46,true,21)
    button("save",tr2("S  存档","S  Save"),1148,207,180,46)
    button("load",tr2("O  读档","O  Load"),962,266,174,46)
    button("box",tr2("H  看框","H  Boxes"),1148,266,180,46,host_game.boxes)


func result() -> void:
    var lesson: bool = s.finish == "lesson"
    var outcome := tr2("两败俱伤  ·  平局","DOUBLE KNOCKOUT  /  DRAW")
    if s.finish == "win":
        outcome = tr2("青岚胜","QINGLAN WINS")
    elif s.finish == "loss":
        outcome = tr2("赤枫胜","CHIFENG WINS")
    elif lesson:
        outcome = tr2("修习完成","DRILL CLEAR")
    strip(800,263,1194,160,Color("181521fa"))
    label(244,246,outcome,35,HONEY,1,0,390)
    var line := "%s  %d   /   %s  %d" % [tr2("青岚","P1"),s.f[0].hp,tr2("赤枫","P2"),s.f[1].hp]
    label(246,295,line,21,RICE)
    track(717,212,400)
    label(915,308,tr2("最后 12 帧","Last 12 frames"),18,MIST,0,1)
    button("enter",tr2("回车  "+("去对练" if lesson else "再来"),"Enter   "+("Spar" if lesson else "Retry")),1155,208,194,50,true)
    button("last",tr2("看末帧","Final frame"),1155,268,194,47,host_game.boxes)


func laboratory() -> void:
    var o: Dictionary = host_game.lab
    strip(800,274,1374,181,Color("161622fa"))
    label(149,223,tr2("单帧判定台","ACTIVE FRAME"),23,HONEY,4,0,186)
    label(149,256,tr2("相距 %d 格","Gap %d") % o.gap,20,RICE)
    button("gap-", "−",147,271,50,39)
    button("gap+", "+",203,271,50,39)
    button("swap",tr2("换边","Swap"),261,271,87,39,o.mirror,18)
    var cmd := [tr2("待机","Wait"),tr2("近斩","Cut"),tr2("长刺","Thrust"),tr2("格挡","Guard")]
    for i in 2:
        var y := 208+i*58
        label(382,y+31,"P"+str(i+1),22,CYAN if not i else RUST,3)
        button("life"+str(i),tr2("生命 ","HP ")+str(o.life[i]),436,y,122,46)
        button("stun"+str(i),tr2("硬直 ","Stun ")+str(o.stun[i]),568,y,124,46)
        button("cmd"+str(i),cmd[o.cmd[i]],704,y,148,46,true)
        var p: Dictionary = s.f[i]
        var out := tr2("剩余 %d 血   硬直 %d","HP %d   Stun %d") % [p.hp,p.stun]
        label(897,y+31,out,21,RICE,4,0,222)
    ln(1135,201,1135,328,Color("64484c"),1.3)
    var verdict := message(s.notice)
    if s.finish == "draw":
        verdict = tr2("同时倒地  ·  平","Double KO")
    elif s.finish == "win" or s.finish == "loss":
        verdict = tr2("单方倒地","Knockout")
    elif s.report.late[0] or s.report.late[1]:
        verdict = message("late")
    if not verdict:
        verdict = tr2("未命中","No contact")
    label(1301,242,verdict,25,HONEY,1,1,272)
    button("example",tr2("切换示例","Next example"),1175,263,254,46)
    label(709,346,tr2("每次点击重算一个有效帧，跳过起手。硬直非零时不能出招或格挡。","Every click resolves one active frame. A stunned fighter cannot attack or guard."),18,MIST,0,1,996)


func controls_sheet() -> void:
    box(0,0,1600,900,Color("100f1bbd"))
    region("cover",Rect2(0,0,1600,900))
    box(226,134,1148,620,Color("191824"))
    box(226,134,1148,4,HONEY)
    label(282,203,tr2("山馆手记","FIELD NOTES"),34,HONEY,1)
    button("help",tr2("关闭   Esc","Close    Esc"),1154,162,165,50)
    var list := [
        ["A  D   /   ←  →",tr2("每两帧最多走一格。看脚下标尺，靠近后再出刀。","Move one cell every two frames. Read the floor scale.")],
        ["J",tr2("近斩在起手后第 3 帧生效。距离 1 至 2 格，伤害 3，硬直 2。","Cut after 3 frames. Range 1–2. Damage 3. Stun 2.")],
        ["K",tr2("长刺在起手后第 4 帧生效。距离 2 至 4 格，伤害 2，硬直 1。","Thrust after 4 frames. Range 2–4. Damage 2. Stun 1.")],
        ["L",tr2("按住格挡，成功挡下硬直 1 帧。起手、收招、硬直中不能格挡。","Hold guard. A block stuns for 1. Cannot guard while busy.")],
        ["1   2   3   4",tr2("步法、对练、同归、判定台。R 重赛，H 显示本帧实际判定框。","Drill, spar, trade or lab. R restarts. H shows this frame's boxes.")],
        ["Space   N",tr2("空格暂停或继续。暂停后按 N 逐帧前进。两排格子分别记录双方动作。","Space pauses or resumes. N advances one frame while paused.")],
        ["B   S   O",tr2("同归预设中 B 自动停在落刀前。暂停后 S 存档，O 读回。","In Trade use B to break before impact. S saves, O loads.")],
        ["?   M   Tab",tr2("操作说明、音效、语言。有效帧互击不分先后，同时倒地判平。","Help, sound, language. Same-frame double knockout is a draw.")]
    ]
    for i in list.size():
        var y := 261+i*52
        ln(282,y+15,1317,y+15,Color("483339"),1)
        label(285,y,list[i][0],22,CYAN,3)
        label(536,y,list[i][1],21,RICE,0,0,772)
    label(801,709,tr2("帧带   起  起手     斩 / 刺  有效     收  收招     移  走位     挡  格挡     互  互击     迟  挡晚     伤  受击     硬  硬直",
        "W Wind   J Cut   K Thrust   R Recover   M Move   G Guard   X Trade   ! Late   H Hit   S Stun"),19,HONEY,0,1,1050)
