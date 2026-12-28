extends SceneTree
## The visitor can only send input and record the displayed viewport.
var active := false
var tick := 0
var n := 0
var prefix := ""
var screens := {12:"start",60:"thrust",126:"drill",240:"win",274:"before",310:"draw",362:"lab",384:"manual",
        406:"lab-whiff",418:"lab-draw",480:"overshoot",516:"close"}
var plan := {
    16:[KEY_D,true],28:[KEY_D,false],35:[KEY_K,true],38:[KEY_K,false],
    68:[KEY_D,true],80:[KEY_D,false],84:[KEY_J,true],87:[KEY_J,false],
    142:[KEY_ENTER,true],143:[KEY_D,true],171:[KEY_D,false],
    174:[KEY_J,true],177:[KEY_J,false],194:[KEY_J,true],197:[KEY_J,false],
    214:[KEY_J,true],217:[KEY_J,false],
    250:[KEY_3,true],258:[KEY_B,true],260:[KEY_B,false],
    281:[KEY_N,true],318:[KEY_R,true],332:[KEY_4,true],375:[KEY_F1,true],
    396:[KEY_ESCAPE,true],430:[KEY_1,true],438:[KEY_D,true],478:[KEY_D,false],490:[KEY_K,true],492:[KEY_K,false],
}

func _init() -> void:
    call_deferred("run")


func run() -> void:
    var destination := OS.get_environment("CAPTURE")
    if destination.is_empty() or not destination.is_absolute_path() or not DirAccess.dir_exists_absolute(destination):
        printerr("CAPTURE must point to an empty absolute directory")
        quit(2)
        return
    if not DirAccess.get_files_at(destination).is_empty() or not DirAccess.get_directories_at(destination).is_empty():
        printerr("Use an empty CAPTURE directory")
        quit(2)
        return
    prefix = destination.path_join("frame-")
    var g = load("res://scenes/hall.tscn").instantiate()
    root.add_child(g)
    current_scene = g
    physics_frame.connect(before_tick)
    RenderingServer.frame_post_draw.connect(capture)
    active = true


func before_tick() -> void:
    if not active:
        return
    tick += 1
    if plan.has(tick):
        var key := InputEventKey.new()
        key.keycode = plan[tick][0]
        key.pressed = plan[tick][1]
        root.push_input(key)
    if tick in [338,344,350,402,408,414]:
        var e := InputEventMouseButton.new()
        e.button_index = MOUSE_BUTTON_LEFT
        e.position = Vector2(1234,282)
        e.pressed = true
        root.push_input(e,true)
    if tick > 552:
        active = false
        print("visitor captures=",n)
        quit(0 if n==screens.size() else 2)


func capture() -> void:
    if not active:
        return
    for mark in screens:
        if tick >= mark and not FileAccess.file_exists(prefix+screens[mark]+".png"):
            var png := root.get_texture().get_image()
            var err := png.save_png(prefix+screens[mark]+".png")
            if err != OK:
                quit(3)
                return
            print("tick=",tick," image=",screens[mark])
            n += 1
