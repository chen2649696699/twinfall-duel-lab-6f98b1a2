extends "res://art/pigment.gd"
## Static print. The animated leaves and banners are separate from the mountain silhouettes.
var brush := RandomNumberGenerator.new()


func _draw() -> void:
    brush.seed = 32904
    band(0, 0, 1600, 600, Color("884059"), Color("ffd582"))
    band(0, 140, 1600, 240, Color("ec695500"), Color("ffb672"))
    for i in range(6,0,-1):
        draw_circle(Vector2(800,343), 104+i*25, Color("ffd8750d"))
    draw_circle(Vector2(800,343), 105, Color("fff1c4"), true,-1,true)
    for i in 36:
        var cx := brush.randf_range(0,1520)
        var cy := brush.randf_range(178,395)
        var w := brush.randf_range(26,247)
        poly([cx,cy,cx+0.42*w,cy-brush.randf_range(2,8),cx+w,cy+2,cx+w*0.18,cy+3],Color("fff1b233"))
    ridge(342,88,0.012,Color("d07361"),1.4)
    band(0, 358, 1600, 84, Color("ecaf7900"), Color("ffbd79"))
    ridge(389,104,0.009,Color("af5c5c"),0.6)
    pagoda(1062,372,0.60,Color("944352"),5)
    pagoda(1173,356,0.43,Color("a24e53"),3)
    ridge(436,114,0.008,Color("814156"),0.12)
    band(0,390,1600,100,Color("ff966800"),Color("fca66d"))
    ridge(485,94,0.012,Color("503350"),1.8)
    pagoda(457,462,0.46, Color("59344c"),3)
    ridge(500,38,0.012,Color("54354d"),0.15)
    for i in 52:
        var x := brush.randf_range(40,1560)
        var y := 542.0 - 7.0 * absf(x-800)/800.0 + brush.randf_range(-2,12)
        pine(x,y,brush.randf_range(51,116),Color("54354d"))
    band(0,467,1600,92,Color("f79a6900"),Color("ec8a59"))
    for i in 12:
        var s := 2.0 + (i % 4)*1.3
        var x := 595 + i*12.0 + 65.0 * sin(i*0.61)
        var y := 278 + i*6.0 + 11.0*cos(i*1.1)
        poly([x-s*1.3,y-s*0.7, x,y-0.4, x+s*1.1,y-s, x+0.4,y+1.7],Color("6f3c47"))
    balcony()
    for side in [1,-1]:
        draw_set_transform(Vector2(0 if side==1 else 1600,0),0,Vector2(side,1))
        maple()
        column_lantern(183)
        draw_set_transform(Vector2.ZERO)
    roof()
    platform()


func ridge(y: float, amp: float, scale_x: float, col: Color, phase: float) -> void:
    var edge := PackedVector2Array()
    var shade := PackedVector2Array()
    for i in 161:
        var x := i * 10.0
        var f := scale_x * x + phase
        var h := (0.46*sin(f) + 0.20*cos(2.7*f) + 0.11*sin(4.4*f) + 0.05*cos(11*f))
        var k := absf(x - 800.0) / 800.0
        var t := y - amp * (h * (0.37+k) + 0.7*k - 0.33) + brush.randf_range(-3,3)
        edge.append(Vector2(x,t))
    draw_polyline(edge, Color("ffd58f"), 2.5, true)
    edge.append_array(PackedVector2Array([Vector2(1600,610),Vector2(0,610)]))
    draw_colored_polygon(edge,col)


func pagoda(x: float,y: float,k: float,ink: Color,tiers: int) -> void:
    draw_set_transform(Vector2(x,y),0,Vector2(k,k))
    poly([-190,227,-112,102,-68,52,0,23,63,42,108,132,166,190,213,260,-215,260],ink)
    box(-38, -tiers*30-5,76,tiers*30+442,ink)
    for t in tiers:
        var cy := -30*t
        var a := 95-t*9
        poly([-a,cy-19,-a*0.80,cy-14,-a*0.44,cy-22,0,cy-46,a*0.44,cy-22,a*0.80,cy-14,
            a,cy-19,a*0.78,cy-7,a*0.5,cy,-a*0.5,cy,-a*0.78,cy-7],ink)
        for dx in [-27,-20,18,25]:
            box(dx,cy,3,8,Color("ffaf66"))
    ln(0,-tiers*30.0,0,-tiers*30.0-63,ink,4)
    for i in 3:
        diamond(0,-tiers*30.0-21-i*10,7-i,ink)
    draw_set_transform(Vector2.ZERO)


func pine(x: float,y: float,h: float,c: Color) -> void:
    poly([x-1,y-h,x+2,y,x-3,y],c)
    for k in 5:
        var half := h * (0.09 + 0.043*k)
        var t := y - h + h * k*0.15
        poly([x,t,x+half,t+0.30*h,x,t+0.24*h,x-half,t+0.29*h],c)


func balcony() -> void:
    band(0,510,1600,80,Color("42243800"),Color("301c33"))
    for i in 21:
        var x := i * 84.0
        box(x-4,513,9,62,Color("4e2d3c"))
        box(x-8,507,17,9,Color("552d38"))
        box(x-6,515,12,2,Color("d17950"))
    for y in [520,554]:
        box(0,y,1600,9,Color("4a2735"))
        box(0,y,1600,2,Color("e78456"))
    box(0,575,1600,38,Color("311e2b"))
    box(0,575,1600,4,Color("9a493f"))
    for i in 16:
        box(i*110,580,5,26,Color("7f3f3c"))


func maple() -> void:
    var dark := Color("321e2e")
    for layer in 3:
        for j in 14:
            var x := brush.randf_range(14,472-layer*25)
            var y := 348 - x*0.28 + brush.randf_range(-30,25) - layer*29
            var scale_leaf := brush.randf_range(0.7,1.5)
            for k in 15:
                var a := brush.randf_range(0.0, TAU)
                var z := brush.randf()
                var i := x + cos(a)*z*63*scale_leaf
                var l := y + sin(a)*z*32*scale_leaf
                var r := scale_leaf*brush.randf_range(6,28)
                var leaf: Color = [Color("ea5935"),Color("b63328"),Color("782137"),Color("492036")][layer+brush.randi_range(0,1)]
                poly([i-r,l+1,i-0.44*r,l-0.36*r,i-0.12*r,l-0.22*r,i,l-0.6*r,
                    i+0.4*r,l-0.26*r,i+r,l-0.4*r,i+0.5*r,l+0.12*r,i-0.25*r,l+0.26*r],leaf)
    poly([-55,574,-16,384,75,330,173,316,295,242,448,245,310,250,202,335,
        98,355,27,397,1,574],dark)
    poly([159,329,233,315,298,329,372,295,427,286,368,301,302,338,233,324,152,342],dark)
    poly([155,335,214,244,303,215,223,252,177,340],dark)
    poly([304,247,391,221,450,162,399,227,334,248],dark)
    poly([389,226,458,230,493,206,462,235,374,232],dark)
    ln(196,300,296,242,Color("f68e51"),2.1)
    for i in 38:
        var x := brush.randf_range(124,487)
        var y := 364-x*0.20+brush.randf_range(-52,71)
        var size := brush.randf_range(2,8)
        poly([x-size,y+size,x,y-size*0.5,x+size*1.4,y-size,x+size*0.65,y+0.5*size],
            Color("da3927") if i%4 else Color("ff9a43"))


func column_lantern(x: float) -> void:
    band(0,0,98,630,Color("1c1927"),Color("241923"))
    box(85,108,13,482,Color("582635"))
    box(98,140,5,465,Color("b95a38"))
    box(103,140,2,463,Color("ed9356"))
    for k in [185,546]:
        box(0,k,110,21,Color("181625"))
        box(0,k+21,109,3,COPPER)
        diamond(79,k+11,5,COPPER)
    poly([0,560,107,560,125,599,0,599],Color("241b2b"))
    box(0,595,130,13,Color("151526"))
    ln(x,116,x,276,INK,3)
    for k in range(4,0,-1):
        oval(x,327,32+k*15,56+k*14,Color("ff73140b"))
    oval(x,325,34,54,Color("82212a"))
    oval(x,325,31,51,Color("e5491f"))
    oval(x,325,21,48,Color("ff8038"))
    oval(x,325,12,48,Color("ffb047"))
    for dy in range(-36,37,8):
        var w := 32.0*sqrt(1.0-pow(dy/54.0,2.0))
        ln(x-w,325+dy,x+w,325+dy,Color("7620278a"),1.5)
    for dy in [267,372]:
        box(x-18,dy,36,12,NIGHT)
        box(x-15,dy+5,30,2,HONEY)
    draw_circle(Vector2(x,325),14,Color("ffce74"))
    diamond(x,325,11,Color("921c26"))
    diamond(x,325,6,Color("ffcd6d"))
    ln(x,382,x,421,Color("ad2b2b"),3)
    diamond(x,396,7,SCARLET)
    poly([x,404,x+4,410,x+7,438,x,431,x-6,438,x-3,411],Color("c8342a"))


func roof() -> void:
    box(0,0,1600,129,Color("15151f"))
    band(0,117,1600,35,Color("281726"),Color("592637"))
    box(0,150,1600,6,Color("ea7846"))
    box(0,156,1600,10,Color("371c2a"))
    for i in 22:
        var x := 80*i
        poly([x,165,x+12,183,x+34,183,x+56,165],Color("37202b"))
        ln(x+16,180,x+31,180,Color("da6a44"),1.6)
    for side in [1,-1]:
        draw_set_transform(Vector2(0 if side==1 else 1600,0),0,Vector2(side,1))
        poly([0,140,345,145,276,178,227,180,189,210,151,218,110,268,0,274],Color("1e1826"))
        poly([85,185,262,171,206,190,170,195,109,239],Color("602738"))
        ln(105,266,149,217,COPPER,2)
        diamond(149,188,14,Color("713040"))
        diamond(149,188,8,COPPER)
        draw_set_transform(Vector2.ZERO)


func platform() -> void:
    band(0,605,1600,272, Color("884531"),Color("201623"))
    var lines := [606,623,650,688,739,809,895]
    for j in 6:
        var t: float = lines[j]
        var h: float = lines[j+1]-t
        for k in 40:
            var x := brush.randf_range(-80,1600)
            var y := t + brush.randf_range(0.10,0.92)*h
            var end := x+brush.randf_range(16,201)
            ln(x,y,end,y,Color("ffaf601f") if k%3 else Color("150e2350"),brush.randf_range(0.8,2.3))
        box(0,t,1600,3,Color("301a25"))
        box(0,t+3,1600,1,Color("ee91534f"))
        for k in range(-3,4):
            var base := 800 + (k+0.4*(j%2)-0.27)*545
            ln(base,t,base+(base-800)*h/540,t+h,Color("261525bc"),2)
    poly([723,606,872,606,1122,822,469,822],Color("fbb55c0b"))
    for i in 60:
        var y := brush.randf_range(609,747)
        var x := 800 + brush.randf_range(-1.0,1.0)*(y-420)
        ln(x,y,x+brush.randf_range(7,80),y,Color("ffb24f39"),1.3)
    for i in 55:
        var x := brush.randf_range(30,1570)
        if abs(x - 800) < 240:
            continue
        var y := brush.randf_range(614,754)
        var r := brush.randf_range(3,11)
        poly([x-r,y+2,x,y-4,x+1.5*r,y-2,x+2,y+2], Color("e44627") if i%3 else COPPER)
