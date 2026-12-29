class_name VolleyEvent
extends RefCounted
## Plain data: "side fired and landed N hits". The view drains these for effects.

var side: int
var hits: int


static func make(p_side: int, p_hits: int) -> VolleyEvent:
	var e := VolleyEvent.new()
	e.side = p_side
	e.hits = p_hits
	return e
