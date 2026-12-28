extends SceneTree
## This test belongs only to the assessor. It checks the untouched preview, not a solution.
func _init() -> void:
    call_deferred("run")


func run() -> void:
    var scene = load("res://scenes/hall.tscn").instantiate()
    root.add_child(scene)
    for code in [KEY_D,KEY_D,KEY_D,KEY_D,KEY_J]:
        for pressed in [true,false]:
            var e := InputEventKey.new()
            e.keycode = code
            e.pressed = pressed
            root.push_input(e)
    var original: Array = scene.poses.duplicate(true)
    var v: Dictionary = scene.trial.contact_frame(original,[1,1])
    var initial := {"actors":original,"frame":0}
    var gap: int = original[1].x-original[0].x
    var ok: bool = gap==2 and scene.command==1 and v.actors==original and v.events.is_empty()
    ok = ok and scene.trial.fixed_step(initial,[1,1])==initial and scene.trial.checkpoint().is_empty()
    print("starter gap=",gap," command=",scene.command," actors unchanged=",v.actors==original,
        " events=",v.events.size()," fixed step unchanged=",scene.trial.fixed_step(initial,[1,1])==initial,
        " checkpoint empty=",scene.trial.checkpoint().is_empty())
    scene.free()
    quit(0 if ok else 1)
