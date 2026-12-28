extends Node
## Short, nonmusical impacts created from damped noise and wood resonances.
## No imported recordings, and no reliance on an audio device for timing.
const RATE := 24000
var players: Array = []
var sounds: Dictionary = {}
var voice := 0


func _ready() -> void:
    if DisplayServer.get_name() == "headless":
        return
    for i in 4:
        var driver := AudioStreamPlayer.new()
        driver.volume_db = -8
        players.push_back(driver)
        add_child(driver)
    sounds.step = make(0.070,140,302,48,0.08,0.25)
    sounds.swing = make(0.123,85,121,8,0.30,0.04)
    sounds.hit = make(0.185,291,811,29,0.37,0.65)
    sounds.parry = make(0.123,776,1530,39,0.18,0.45)
    sounds.cross = make(0.302,193,570,16,0.48,0.69)


func make(length: float,low: float,high: float,decay: float,grain: float,tone: float) -> AudioStreamWAV:
    var frames := int(RATE * length)
    var buf := PackedByteArray()
    buf.resize(frames*2)
    var random := RandomNumberGenerator.new()
    random.seed = int(high)
    var filter := 0.0
    for i in frames:
        var t := i / float(RATE)
        var u := t / length
        var contact := minf(t*1450.0,1.0)*exp(-decay*t)
        var air := random.randf_range(-1,1)
        filter = lerpf(filter,air,0.21)
        var pressure := (air-filter)*grain*exp(-100*t)
        if low == 85:
            pressure = filter*grain*sin(u*PI)*2.6
            contact = 1.0-u
        var resonant := sin(TAU*low*t)*0.64 + sin(TAU*high*t)*0.29
        var value := (tone*resonant+pressure)*contact*minf(1.0,(1.0-u)*8.0)
        buf.encode_s16(i*2,roundi(clampf(value,-0.93,0.93)*32767))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = RATE
    wav.data = buf
    return wav


func play(tag: String) -> void:
    if players.is_empty() or not sounds.has(tag):
        return
    var player: AudioStreamPlayer = players[voice]
    voice = (voice+1) % players.size()
    player.stream = sounds[tag]
    player.play()


func hush() -> void:
    for v in players:
        v.stop()


func _exit_tree() -> void:
    hush()
    for v in players:
        v.stream = null
    sounds.clear()
    players.clear()
