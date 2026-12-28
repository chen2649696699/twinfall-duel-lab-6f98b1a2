extends Node2D
## Twinfall ink toolkit. Each stroke is drawn at a sixteen-by-nine design size.
const RICE := Color("fff2d4")
const INK := Color("151722")
const NIGHT := Color("11121c")
const COPPER := Color("d99563")
const HONEY := Color("f9be64")
const MIST := Color("cfc2aa")
const CYAN := Color("84e2cf")
const RUST := Color("fa7050")
const JADE := Color("115258")
const SCARLET := Color("ac3025")
const FLOOR_Y := 670.0
const CELL := 109.0
static var faces: Array[Font] = []
static var cn := false


static func prepare() -> void:
    if not faces.is_empty():
        return
    var sans := SystemFont.new()
    sans.font_names = ["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","Heiti SC","WenQuanYi Zen Hei"]
    var display := SystemFont.new()
    display.font_names = ["Songti SC","STSong","Noto Serif CJK SC","Source Han Serif SC","SimSun"]
    var digits := SystemFont.new()
    digits.font_names = ["Avenir Next Condensed","DIN Condensed","Arial Narrow","DejaVu Sans"]
    var numbers := SystemFont.new()
    numbers.font_names = ["SF Mono","Menlo","Consolas","Liberation Mono","DejaVu Sans Mono"]
    cn = complete(sans)
    var normal: Font = sans if cn else ThemeDB.fallback_font
    var painted: Font = display if cn and complete(display) else normal
    var weight := FontVariation.new()
    weight.base_font = painted
    weight.variation_embolden = 0.55
    var heavy := FontVariation.new()
    heavy.base_font = normal
    heavy.variation_embolden = 0.55
    faces.assign([normal, weight, digits, numbers, heavy])


static func tr2(zh: String, en: String) -> String:
    return zh if cn else en


func label(x: float, y: float, word: String, sz: int, ink := RICE, face := 0, anchor := 0, fit := 0.0) -> void:
    if word.is_empty():
        return
    var f: Font = faces[face]
    var width := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    if fit > 0.0 and width > fit:
        sz = maxi(10, int(sz * fit / width))
        width = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    var left := x - width * (0.5 if anchor == 1 else (1.0 if anchor == 2 else 0.0))
    draw_string(f, Vector2(roundf(left),roundf(y)), word, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ink)


func box(x: float, y: float, w: float, h: float, ink: Color) -> void:
    draw_rect(Rect2(x,y,w,h), ink)


func ln(x1: float, y1: float, x2: float, y2: float, ink: Color, weight := 1.0) -> void:
    draw_line(Vector2(x1,y1), Vector2(x2,y2), ink, weight, true)


func poly(coords: Array, ink: Color) -> void:
    var points := PackedVector2Array()
    for i in range(0, coords.size(), 2):
        points.append(Vector2(coords[i],coords[i+1]))
    draw_colored_polygon(points, ink)


func band(x: float, y: float, w: float, h: float, top: Color, bottom: Color) -> void:
    var pts := PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)])
    draw_polygon(pts, PackedColorArray([top,top,bottom,bottom]))


func oval(x: float, y: float, rx: float, ry: float, ink: Color) -> void:
    var points := PackedVector2Array()
    for i in 32:
        points.append(Vector2(x + rx * cos(i * TAU / 32.0), y + ry * sin(i * TAU / 32.0)))
    draw_colored_polygon(points, ink)


func diamond(x: float, y: float, radius: float, ink: Color) -> void:
    poly([x,y-radius, x+radius,y, x,y+radius, x-radius,y],ink)


static func column(cell: float) -> float:
    return 800.0 + (cell - 6.0) * CELL

# Script coverage includes the tutorial and all modal states.
static func complete(type: Font) -> bool:
    var glyphs := "、。一上下不两个中为习了互仍伤位住余作使例保修俱倒停先关再出击刀分切判别到刺前剩力功动单去参双反受变可台右同后命和回围在地多够太失好始子存完定实害对将尺局展山岚左已带帧平并开式归当录往待得快成我或手把招持按挡换排操收改效数文斩新方时明显晚暂最有木未末本机来枫标格框档模次正步每没法演点照生用皆盖目直相看硬示离移空端第算练终结继续胜能脚自至范落蓄血覆言训记设试语说请读败贴赛赤走起距跳身车边过近进远迟退选逐重长闭际陪零青静非靠音项预馆，"
    for i in glyphs.length():
        if not type.has_char(glyphs.unicode_at(i)):
            return false
    return true
