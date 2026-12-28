extends RefCounted
## One immutable combat frame. The two contact tests precede all damage.
## World cells, not the rendered poses, determine contact.

const WAIT := 0
const CUT := 1
const LUNGE := 2
const GUARD := 3
const LOW := [0, 1, 2, 0]
const HIGH := [0, 2, 4, 0]
const DAMAGE := [0, 3, 2, 0]
const SHOCK := [0, 2, 1, 0]


static func volume(x: int, facing: int, move: int) -> Rect2i:
    if move != CUT and move != LUNGE:
        return Rect2i(x, 0, 0, 1)
    var start: int = x + (LOW[move] if facing > 0 else -HIGH[move])
    return Rect2i(start, 0, HIGH[move] - LOW[move] + 1, 1)


static func check(target: Vector2i, command: int, incoming: int) -> Vector2i:
    if incoming == WAIT:
        return Vector2i(target.x, maxi(0, target.y - 1))
    if command == GUARD and target.y == 0:
        return Vector2i(target.x, 1)
    return Vector2i(maxi(0, target.x - DAMAGE[incoming]), maxi(target.y, SHOCK[incoming]))


static func resolve(x: int, y: int, left: Vector2i, right: Vector2i, c1: int, c2: int) -> Dictionary:
    var a := c1 if left.y == 0 else WAIT
    var b := c2 if right.y == 0 else WAIT
    var direction := signi(y - x)
    var attack_a := volume(x, direction, a)
    var attack_b := volume(y, -direction, b)
    var ab := a if attack_a.has_point(Vector2i(y, 0)) else WAIT
    var ba := b if attack_b.has_point(Vector2i(x, 0)) else WAIT
    var first := check(left, a, ba)
    var second := check(right, b, ab)
    return {
        "stats": [first, second],
        "touch": [ab, ba],
        "action": [a, b],
        "boxes": [[attack_a.position.x, attack_a.size.x], [attack_b.position.x, attack_b.size.x]],
        "result": result(first.x, second.x),
    }


static func result(a: int, b: int) -> String:
    if a == 0 and b == 0:
        return "draw"
    if a == 0:
        return "loss"
    if b == 0:
        return "win"
    return "play"
