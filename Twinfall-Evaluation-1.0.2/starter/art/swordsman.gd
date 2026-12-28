extends "res://art/pigment.gd"
## Local axes follow the fighter. The blade, arms, hips and knees have separate pivots.
var team := 0
var cloth: Color
var fold: Color
var trim: Color
var silk: Color
var sash: Color
var dye: Color
var locks: Color
var shine: Color
const SKIN := Color("e49c6d")
const LIT := Color("ffcd91")
const BRONZE := Color("ae523b")
const FRAME := Color("161723")
var age := 0.0
var frame: Dictionary
var mix := 0.0
var move_blend := 0.0
var advancing := 0.0
var collapse := 0.0
var attack := 0.0
var struck := 0.0
var guard := 0.0
var progress := 0.0
var face := 1.0
var pace := 0.0
var blade := 0
var ready_pose := false
var single := false


func outfit(index: int) -> void:
    team = index
    cloth = Color("1d5d66") if not team else Color("96344a")
    fold = Color("122d43") if not team else Color("471e37")
    trim = Color("41a39a") if not team else Color("df6746")
    silk = CYAN if not team else Color("ffb56a")
    sash = Color("f4b84f") if not team else Color("ff5232")
    dye = Color("9c512d") if not team else Color("9f2033")
    locks = Color("202039") if not team else Color("d8c3af")
    shine = Color("41405d") if not team else Color("fff1cc")


func pose(data: Dictionary, direction: int, t: float, interp: float, ended: float, exact := false) -> void:
    frame = data
    age = t
    face = float(direction)
    mix = clampf(interp,0,1)
    single = exact
    var walk := smoothstep(0.0,1.0,mix) if not exact else 1.0
    position = Vector2(column(lerpf(data.old,data.x,walk)),FLOOR_Y)
    scale = Vector2(face,1)
    var path := float(data.x - data.old)
    advancing = signf(path) * face
    move_blend = sin(walk*PI)*absf(path)
    collapse = smoothstep(0.0,0.42,ended) if data.hp == 0 else 0.0
    struck = clampf(data.stun * 0.32 + (0.66 if data.contact and not data.guard else 0.0),0,1)
    guard = 1.0 if data.guard else 0.0
    blade = data.skill
    if data.last in [1,2]:
        blade = data.last
    attack = 0
    progress = 0
    if blade in [1,2]:
        var n := 3.0 if blade == 1 else 4.0
        if data.wind > 0:
            progress = clampf(1.0 - (data.wind - mix)/n,0,1)
        elif data.last in [1,2]:
            attack = 1.0
        elif data.rest > 0:
            attack = (data.rest - mix)/(4.0 if blade == 1 else 5.0)
            if data.rest == 1:
                attack = 0.18*(1.0-mix)
    pace = sin(age*2.7 + team*1.8)
    ready_pose = not blade and not data.stun and not data.guard
    queue_redraw()


func _draw() -> void:
    if frame.is_empty():
        return
    var ko := collapse
    if ko > 0.0:
        attack *= 1.0 - ko
    var stretch := attack * (67.0 if blade == 2 else 21.0)
    var tilt := stretch * 0.5 - progress*21.0 - struck*19.0 + move_blend*12.0*advancing
    var bend := ko*59 + progress*8 + guard*7 + attack*6 + pace*1.7 - move_blend*11
    var waist := Vector2(-32 + tilt*0.46, -120+bend)
    var shoulder := waist + Vector2(9 + tilt*0.45, -76+ko*25)
    var throat := shoulder + Vector2(9 + tilt*0.16 - struck*13.0, -19 + ko*14)
    var skull := throat + Vector2(4 - 7*struck + ko*18, -19 + ko*16)
    var lead_foot := Vector2(41 + 0.26*stretch - ko*35, -10 - move_blend*8)
    var trail_foot := Vector2(-125 - 0.35*stretch + ko*24,-9)
    var lead_knee := lead_foot + Vector2(0,-68 + ko*48)
    var trail_knee := waist + Vector2(-67 + move_blend*10, 43 - ko*25)
    var grip := shoulder + Vector2(88 + stretch,52 + pace*4)
    var angle := -0.53 + pace*0.035
    if team:
        grip += Vector2(-6,-4)
        angle = -0.71 - pace*0.025
    if progress > 0.0:
        if blade == 1:
            grip = grip.lerp(shoulder + Vector2(-10,-62),smoothstep(0,0.8,progress))
            angle = lerpf(angle,-3.57,smoothstep(0,0.95,progress))
        else:
            grip = grip.lerp(shoulder+Vector2(8,40),progress)
            angle = lerpf(angle,0.025,progress)
    if attack > 0.0:
        if blade == 1:
            grip = grip.lerp(shoulder + Vector2(116,66),attack)
            angle = lerpf(angle,0.53,attack)
        else:
            grip = grip.lerp(shoulder+Vector2(141,4),attack)
            angle = lerpf(angle,-0.025,attack)
    if guard > 0:
        grip = shoulder + Vector2(75,66)
        angle = -1.26
    if struck > 0.0 and not guard and attack < 0.3:
        grip += Vector2(-27,24)*struck
        angle = lerpf(angle,0.19,struck)
    grip = grip.lerp(waist + Vector2(89,14),ko)
    angle = lerpf(angle,0.055,ko)
    var axis := Vector2(cos(angle),sin(angle))
    var far_hand := grip + axis*11
    var near_hand := grip - axis*20
    var far_elbow := elbow(shoulder + Vector2(12,2),far_hand,61.0,-4)
    var near_elbow := elbow(shoulder + Vector2(-13,1),near_hand,61.0,18)
    var shadow := 1.0-0.7*ko
    oval(-28,-2,159,14,Color("140f23a8"))
    oval(-28,-4,128,7,Color("14111bbb"))
    if attack > 0.38 and frame.last in [1,2] and ko < 0.2:
        sweep(grip,angle)
    line_knot(skull,throat,waist,shadow)
    leg(waist+Vector2(-14,1),trail_knee,trail_foot,false)
    leg(waist+Vector2(11,0),lead_knee,lead_foot,true)
    back_panels(waist)
    arm(shoulder+Vector2(12,2),far_elbow,far_hand,false)
    jacket(waist,shoulder,throat)
    hair_and_face(skull)
    ribbon(throat)
    blade_at(grip,angle)
    glove(far_hand,angle)
    arm(shoulder+Vector2(-13,1),near_elbow,near_hand,true)
    glove(near_hand,angle)
    if frame.contact and not guard and ko < 0.01:
        ln(shoulder.x-24,shoulder.y-24,waist.x+37,waist.y,Color("ffdaaeaf"),4)


func elbow(start: Vector2,end: Vector2,length: float,drop: float) -> Vector2:
    var v := end-start
    var mid := start.lerp(end,0.50)
    var rise := sqrt(maxf(0,length*length-0.25*v.length_squared()))
    var normal := Vector2(-v.y,v.x).normalized()
    if v.x < 0:
        normal = -normal
    return mid + normal*rise + Vector2(-10,drop)


func leg(hip: Vector2,knee: Vector2,foot: Vector2,lit: bool) -> void:
    # Wrapped shin, cloth gaiter, the sole, and two overlapping pleats.
    var high := cloth if lit else fold
    var dark := fold.darkened(0.27) if lit else FRAME
    var ankle := foot + Vector2(0,-10)
    var shank := ankle-knee
    var n := maxf(shank.length(),1)
    draw_set_transform(knee,shank.angle()-PI/2)
    poly([-20,-6,19,-6,14,n-2,9,n+8,-10,n+8,-14,n],FRAME)
    poly([-12,2,14,2,10,n,-4,n], Color("43323b"))
    for k in range(3):
        var yy := n*(0.20+0.22*k)
        ln(-11,yy+6,12,yy-2, BRONZE if team else Color("54606c"),4)
    ln(14,n-12,13,n+3,sash,2)
    draw_set_transform(foot)
    poly([-14,-12,10,-12,19,-7,35,-2,36,6,25,9,-15,8,-19,5], FRAME)
    poly([-15,-8,7,-10,21,-4,29,0,4,1,-13,-2],Color("63424a"))
    ln(-12,5,31,5,Color("c28552"),2)
    ln(4,-9,10,0,COPPER,2)
    var v := knee-hip
    n = v.length()
    draw_set_transform(hip,v.angle()-PI/2)
    poly([-33,-11,26,-12,34,n*0.54,29,n+15,7,n+23,-34,n+15,-42,n*0.5], FRAME)
    poly([-30,-8,23,-9,30,n*0.54,25,n+12,5,n+18,-31,n+12,-38,n*0.53], dark)
    poly([-27,0,12,3,22,n*0.64,5,n+10,-14,n*0.61], high)
    poly([-22,n*0.29,-14,n*0.61,5,n+10,-24,n+8],high.darkened(0.28))
    poly([0,6,-6,11,7,n*0.72], dark)
    ln(-30,4,-37,n*0.54,trim if lit else cloth,2)
    ln(-29,n+8,6,n+16,high.lightened(0.15),2)
    draw_set_transform(Vector2.ZERO)


func back_panels(waist: Vector2) -> void:
    draw_set_transform(waist,progress*0.12-attack*0.19+collapse*0.42)
    var lift := 11.0*pace - attack*18.0
    poly([-21,-20,-46,6,-87,54+lift,-30,66,4,58,36,49,25,-7],FRAME)
    poly([-16,-17,-37,6,-80,53+lift,-26,60,2,54,26,45,18,-4],fold)
    poly([-31,8,-68,52+lift,-39,48,-15,19,-28,51,-3,46,3,8],cloth)
    poly([13,3,24,3,60,44,8,58,-7,51],FRAME)
    poly([13,3,22,4,56,42,11,51],cloth)
    poly([23,16,43,39,31,37],trim)
    ln(52,42,13,48,sash,2.4)
    ln(-75,53+lift,-32,58,trim,2.0)
    draw_set_transform(Vector2.ZERO)


func arm(shoulder: Vector2, joint: Vector2,hand: Vector2,lit: bool) -> void:
    var ink := cloth if lit else fold
    var trim2 := trim if lit else fold
    var v := joint - shoulder
    var n := maxf(v.length(),5.0)
    draw_set_transform(shoulder,v.angle()-PI/2)
    poly([-19,-7,-8,-21,10,-21,25,-10,35,n-5,34,n+14,-13,n+18,-25,n*0.48],FRAME)
    poly([-17,-6,-7,-16,7,-17,21,-7,30,n-6,30,n+11,-11,n+14,-20,n*0.48],ink)
    poly([-16,0,-7,-15,7,-16,17,-6,-3,2,-16,n*0.41],trim2)
    poly([-12,n*0.7,8,6,21,n-2,0,n+12,-13,n+11],fold)
    poly([12,22,29,n+9,13,n+12,18,n-11],ink.darkened(.12))
    ln(-10,n+8,29,n+4,trim2,3)
    if lit:
        diamond(-1,6,10,fold)
        diamond(-1,6,7,silk)
        diamond(-1,6,4,ink)
    v = hand - joint
    n = maxf(v.length(),5.0)
    draw_set_transform(joint,v.angle()-PI/2)
    poly([-15,-9,13,-9,12,n-1,-10,n+2,-17,12],FRAME)
    poly([-11,-3,11,-4,8,n-1,-6,n],Color("51313a"))
    poly([-9,0,7,2,7,n-5,-3,n],fold)
    for i in 4:
        var t := n * (0.17+0.19*i)
        ln(-11,t+6,9,t-2,Color("bc854f") if i == 3 else Color("896654"),3)
    ln(-12,2,-8,n-6,silk if lit else fold,1.6)
    draw_set_transform(Vector2.ZERO)


func glove(p: Vector2,a: float) -> void:
    draw_set_transform(p,a)
    poly([-12,0,-8,-11,6,-12,12,-5,11,10,2,15,-10,11],FRAME)
    poly([-7,0,-6,-8,7,-8,10,-4,6,7,-4,9],SKIN)
    for i in [-1,4]:
        ln(i,-7,i+2,7,BRONZE,2)
    ln(-6,-8,6,-8,LIT,2)
    draw_set_transform(Vector2.ZERO)


func jacket(waist: Vector2, shoulder: Vector2, throat: Vector2) -> void:
    var body := shoulder-waist
    var h := body.length()
    draw_set_transform(waist,body.angle()+PI/2)
    poly([-37,-h+22,-33,-h-3,-7,-h-17,27,-h-12,41,-h+18,30,-13,29,8,-31,10,-30,-27],FRAME)
    poly([-32,-h+19,-29,-h,-6,-h-13,24,-h-7,35,-h+18,26,-14,21,7,-26,7],fold)
    poly([-22,-h+4,1,-h-11,17,-h+26,-8,-10,-27,-19],cloth)
    poly([16,-h+22,23,-h-6,35,-h+18,24,-10,-3,-9],trim)
    poly([3,-h+3,29,-h+12,4,-h+29,-14,-h+18],Color("f2c899"))
    poly([-12,-h+3,-4,-h-1,23,-h+28,15,-h+43],FRAME)
    poly([23,-h+3,32,-h+8,-4,-h+61,-7,-h+44],fold)
    ln(28,-h+6,3,-h+44,silk,2.5)
    poly([-31,-17,-10,-9,28,-20,32,-2,14,6,-28,7],FRAME)
    poly([-30,-14,11,-10,28,-17,29,-6,-1,1,-29,2],dye)
    ln(-26,-9,9,-7,sash,5.2)
    ln(7,-7,27,-12,sash,4.2)
    diamond(-27,-8,9,sash)
    diamond(-27,-8,4,fold)
    for i in 3:
        ln(-16+5*i,-12,-13+5*i,-5,Color("f7bb77"),1.6)
    draw_set_transform(Vector2.ZERO)
    draw_line(throat+Vector2(-8,-20),shoulder+Vector2(2,1),BRONZE,20,true)


func line_knot(skull: Vector2,throat: Vector2,waist: Vector2,power: float) -> void:
    draw_set_transform(skull,0.06*pace + 0.2 * collapse)
    var wave := sin(3.4*age+team)
    var dark := Color("3d3040") if team else Color("16182c")
    if team:
        var tail := wave*5.0
        var joint := Vector2(-23,-26)
        var turn := attack * 0.55 + progress*0.16 + collapse*0.22
        draw_set_transform(skull + joint - joint.rotated(turn),turn)
        poly([-12,-25,-35,-43,-52,-33,-81,-23,-117,31+tail,-153,41+tail,
            -144,57+tail,-85,35+tail,-68,18+tail,-76,50+tail,-51,30+tail,-33,-12,-9,-9],dark)
        poly([-19,-27,-35,-38,-53,-26,-75,-18,-114,34+tail,-140,42+tail,
            -102,40+tail,-66,10+tail,-41,-17],locks)
        poly([-24,-25,-38,-34,-71,-19,-52,-21,-68,3+tail,-45,-12],shine)
        ln(-42,-34,-36,-17,sash,5.0)
    else:
        oval(-17,-34,16,13,FRAME)
        oval(-17,-36,12,8,locks)
        ln(-24,-27,-9,-34,sash,4)
        poly([-16,-33,-32,-44,-66,-40,-54,-36,-81,-28,-52,-27,-29,-36],FRAME)
        poly([-21,-29,-68,-16,-101,-26+wave*3,-75,-14+wave*4,-82,-10+wave*5,-53,-12,-23,-22],sash)
    draw_set_transform(throat,0.08*pace+0.23*collapse)
    var rise := wave*8.0 - 23*attack + 5*guard
    poly([0,-7,-41,-10,-82,1+rise,-151,-20+rise,-181,-9+rise,-148,-7+rise,
        -121,10+rise,-74,14+rise,-40,7,4,16],dye)
    poly([-4,-7,-44,-12,-82,0+rise,-151,-23+rise,-186,-6+rise,-151,-14+rise,
        -104,4+rise,-72,7+rise,-33,-2],sash)
    poly([-3,0,-70,29+rise,-116,20+rise,-154,37+rise,-132,37+rise,-115,30+rise,
        -68,45+rise,-24,19,2,18],cloth if team else trim)
    draw_set_transform(waist)
    var flick := 12.0 * power * sin(age*3.2)
    poly([-23,-15,-93,6+flick,-145,4+flick,-131,14+flick,-155,29+flick,
        -76,17+flick,-25,1],sash)
    poly([-26,-13,-62,12,-113,32+flick,-90,33+flick,-97,42+flick,-48,20,-20,2],dye)
    draw_set_transform(Vector2.ZERO)


func hair_and_face(p: Vector2) -> void:
    draw_set_transform(p,0.09+progress*0.09+attack*0.04+collapse*0.53-struck*0.18)
    poly([-26,-10,-15,-29,15,-27,30,-16,29,-1,34,8,27,10,23,22,13,29,-3,24,-21,13],FRAME)
    poly([-10,-14,16,-22,26,-13,25,0,30,6,25,7,20,21,11,24,-6,17,-15,0],SKIN)
    poly([4,-16,20,-15,25,-10,23,-4,27,7,21,6,15,11,10,4],LIT)
    poly([-9,-1,1,-1,10,13,23,11,20,21,10,25,-7,16],BRONZE)
    poly([7,-2,26,-4,22,4,17,5],FRAME)
    if not collapse and not struck:
        poly([12,0,23,-2,21,2,18,3],Color("fff5ce"))
        ln(20,-2,20,2,FRAME,2)
    ln(10,-4,25,-6,FRAME,2.8)
    poly([-28,-22,-14,-34,11,-33,30,-24,35,-16,29,-18,33,-9,16,-13,5,-4,
        -9,0,-7,13,-14,10,-25,24,-24,12,-39,20,-31,-1,-39,-1],FRAME)
    poly([-26,-21,-14,-30,10,-29,26,-22,28,-17,7,-14,-3,-2,-4,-9,-18,-1,-28,9,-26,-5,-35,-4],locks)
    poly([-30,-17,-12,-28,13,-27,24,-22,1,-21,-11,-15,-9,-21],shine)
    if team:
        poly([0,-22,30,-16,17,-13,5,8,5,-10,-17,0],locks)
        poly([9,-21,33,-13,18,-12,7,-2,14,-14],shine)
        poly([-9,8,25,10,21,23,13,29,-10,21],FRAME)
        ln(-2,15,20,20,trim,2.2)
        ln(1,13,11,16,COPPER,1.6)
    else:
        poly([-25,-13,22,-16,30,-12,-16,-5],trim)
        ln(-12,-10,23,-13,silk,2)
        poly([-18,2,-5,5,3,21,9,24,23,20,19,25,9,32,-8,23],FRAME)
        ln(10,16,22,14,FRAME,2.2)
        ln(17,6,13,13,BRONZE,1.8)
    oval(-10,3,6,7,SKIN)
    diamond(-10,9,3.6,sash)
    draw_set_transform(Vector2.ZERO)


func ribbon(p: Vector2) -> void:
    draw_set_transform(p)
    poly([-30,-9,4,-3,24,-8,23,3,5,14,-18,13,-33,3],FRAME)
    poly([-26,-6,-4,-1,22,-5,18,3,6,10,-14,10,-28,1],dye)
    poly([-26,-7,8,-2,21,-5,11,3,-7,6,-23,0],sash)
    draw_set_transform(Vector2.ZERO)


func blade_at(grip: Vector2,angle: float) -> void:
    draw_set_transform(grip,angle)
    # A blunt oak practice sword with ribs in the cloth wrap.
    poly([-55,-8,14,-8,136,-10,187,-15,197,-13,196,-6,181,-1,58,7,-55,7],NIGHT)
    poly([-53,-5,37,-5,145,-8,189,-12,194,-10,181,-4,41,4,-53,5],Color("9e4936"))
    poly([27,-5,150,-8,189,-12,194,-10,184,-7,140,-4,26,1],Color("ed9b57"))
    ln(38,-5,188,-12,Color("ffe89d"),2)
    ln(44,1,128,-2,Color("733737"),1.5)
    ln(-52,-7,-52,6,HONEY,4)
    for i in 9:
        var dx := i*7-48
        ln(dx,4,dx+3,-6,Color("5b363c"),3.0)
    poly([20,-16,28,-13,30,13,23,16],FRAME)
    ln(24,-12,26,12,HONEY,3.0)
    draw_set_transform(Vector2.ZERO)


func sweep(grip: Vector2,a: float) -> void:
    if blade == 2:
        for d in [4,22,44]:
            var y: float = grip.y - d*0.7
            poly([grip.x-98,y+11,grip.x+163,y,grip.x+306,y+6,grip.x+201,y+7],Color(silk,0.4))
        ln(grip.x+20,grip.y,grip.x+277,grip.y-13,Color("fff2ad"),4.4)
    else:
        var center := grip - Vector2(64,20)
        for j in 2:
            var pts := PackedVector2Array()
            for k in 29:
                var w := k/28.0
                pts.append(center + Vector2.from_angle(a-2.4+2.42*w)*(246-j*32))
            draw_polyline(pts, Color(silk,0.36),16-j*6,true)
            draw_polyline(pts, Color("fff3da"),3.5-j,true)
