extends RefCounted
## Student seam. The supplied scene handles input and drawing only.
## See the brief before filling in the integer-frame duel rules.

func contact_frame(actors: Array, intentions: Array) -> Dictionary:
    # TODO: compute contact and resolve the two actions against a shared snapshot.
    return {"actors": actors.duplicate(true), "intent": intentions.duplicate(), "events": []}


func fixed_step(snapshot: Dictionary, input: Array) -> Dictionary:
    # TODO: timing, movement, opponent, lesson state and round transitions.
    return snapshot.duplicate(true)


func checkpoint() -> Dictionary:
    # TODO: return a complete, portable paused snapshot.
    return {}
