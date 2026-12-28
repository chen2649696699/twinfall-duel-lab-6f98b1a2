extends "res://art/pigment.gd"
## A runnable stage and an input inspector. No damage logic is supplied.
const Yard = preload("res://art/courtyard.gd")
const Figure = preload("res://art/swordsman.gd")
const Trial = preload("res://code/exercise.gd")
var actors := []
var poses := []
var panel
var age := 0.0
var gap := 6
var command := 0
var trial = Trial.new()
var view: Dictionary


func _ready() -> void:
    prepare()
    if "--english" in OS.get_cmdline_user_args():
        cn = false
    add_child(Yard.new())
    for i in 2:
        var actor := Figure.new()
        actor.outfit(i)
        actors.append(actor)
        add_child(actor)
        poses.append({"x":3+6*i,"old":3+6*i,"hp":7,"wind":0,"rest":0,"stun":0,
            "stride":0,"guard":false,"skill":0,"last":0,"contact":0})
    panel = Node2D.new()
    add_child(panel)
    panel.draw.connect(legend)
    sample()


func sample() -> void:
    poses[0].x = 9-gap
    poses[0].old = poses[0].x
    poses[0].guard = command == 3
    poses[0].last = command
    view = trial.contact_frame(poses,[command,0])
    panel.queue_redraw()


func _process(delta: float) -> void:
    age += delta
    for i in 2:
        actors[i].pose(view.actors[i],1-2*i,age,0,0,true)


func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_LEFT,KEY_A: gap = mini(6, gap+1)
            KEY_RIGHT,KEY_D: gap = maxi(1, gap-1)
            KEY_J: command = 1
            KEY_K: command = 2
            KEY_L: command = 3
            KEY_R:
                command = 0
                gap = 6
            KEY_SPACE: command = 0
            _: return
        sample()


func title(cx: float, y: float, text: String, size: int, tint: Color) -> void:
    var f: Font = faces[0]
    var w := f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
    panel.draw_string(f,Vector2(cx-w*0.5,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)


func legend() -> void:
    title(800,46,tr2("两把木刀同时落下    /    起始工程","TWINFALL    /    STARTER"),30,HONEY)
    title(800,95,tr2("场景与动作预览     判定和对战由你完成","Scene and pose inspector    Build the duel and the referee"),23,RICE)
    panel.draw_rect(Rect2(0,699,1600,201),NIGHT)
    title(800,763,tr2("格距  %d       指令  %d","GAP  %d       ACTION  %d") % [gap,command],28,CYAN)
    title(800,823,tr2("A / D   调整距离      J   近斩      K   长刺      L   格挡      空格   待机      R   重置",
        "A / D   Change gap     J   Cut     K   Thrust     L   Guard     Space   Idle     R   Reset"),22,RICE)
    title(800,869,"res://code/exercise.gd",18,MIST)
