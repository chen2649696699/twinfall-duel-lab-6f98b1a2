extends "res://art/pigment.gd"
## Decorative strokes live entirely on the display clock.
var contact := 0.0
var origin := Vector2.ZERO
var hue := HONEY
var strong := false
var leaf_time := 0.0


func mark(p: Vector2, ink: Color, both: bool) -> void:
    origin = p
    contact = 0.32 if both else 0.21
    hue = ink
    strong = both


func paint(age: float,delta: float) -> void:
    leaf_time = age
    contact = maxf(0.0,contact-delta)
    queue_redraw()


func _draw() -> void:
    for i in 25:
        var f := fposmod(leaf_time*(0.037+0.007*(i%5)) + i*0.223,1)
        var x := fposmod(130 + i*342.6 + 224*f + 15*sin(f*17 + i),1320) + 130
        var y := 160+f*501
        var c := Color("e53e22") if i%3 else Color("ffee8b")
        c.a = 0.77*sin(f*PI)
        var radius := 3.0 + 0.8*(i%6)
        draw_set_transform(Vector2(x,y),2.7*f+i,Vector2(1,0.30+0.6*absf(sin(i+f*29))))
        poly([-radius,0,-0.4*radius,-1,-0.6*radius,-radius,0,-0.52*radius,
            0.7*radius,-radius,0.43*radius,-0.5, radius,0,0.2*radius,2,0,4],c)
    draw_set_transform(Vector2.ZERO)
    if contact <= 0:
        return
    var power := contact / (0.32 if strong else 0.21)
    var size := 148.0 if strong else 88.0
    if power > 0.7:
        draw_circle(origin,size*0.3*power,Color(RICE,power*0.68))
        diamond(origin.x,origin.y,0.62*power*size,Color(hue,power*0.61))
    for i in range(15 if strong else 10):
        var a := i*2.399
        var v := Vector2.from_angle(a)
        var k := (1-power*power)*(size + 2.4*(i%5))
        var tip := origin+v*k + Vector2(0,24*(1-power)*(1-power))
        draw_line(tip,tip - v*(size*0.32*power),Color(hue if i%2 else RICE,power),2+i%4,true)
