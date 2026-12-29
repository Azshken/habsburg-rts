class_name BattleView
extends Node2D
## Placeholder view: reads Battle state and draws rectangles. Never contains sim rules.

const PX_PER_M := 2.0

# Line formation of soldier slots: FILES across, as many ranks as the regiment needs.
const FILES := 30
const SLOT := Vector2(4.0, 10.0)
const GAP := 2.0

var battle: Battle

var _flashes: Array[Dictionary] = []  # {side, t}
var _popups: Array[Dictionary] = []   # {pos, text, t}


func add_events(events: Array[VolleyEvent]) -> void:
	for e in events:
		_flashes.append({"side": e.side, "t": 0.12})
		var target_side := Battle.Allegiance.ENEMY if e.side == Battle.Allegiance.PLAYER else Battle.Allegiance.PLAYER
		_popups.append({"pos": _center_for(target_side) + Vector2(0, -150), "text": "-%d hits" % e.hits, "t": 0.9})


func _process(delta: float) -> void:
	for i in range(_flashes.size() - 1, -1, -1):
		_flashes[i].t -= delta
		if _flashes[i].t <= 0.0:
			_flashes.remove_at(i)
	for i in range(_popups.size() - 1, -1, -1):
		_popups[i].t -= delta
		if _popups[i].t <= 0.0:
			_popups.remove_at(i)
	queue_redraw()


func _draw() -> void:
	if battle == null:
		return
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.13, 0.17, 0.12))
	_draw_regiment(battle.player, Color(0.33, 0.55, 0.92), _center_for(Battle.Allegiance.PLAYER))
	_draw_regiment(battle.enemy, Color(0.88, 0.36, 0.28), _center_for(Battle.Allegiance.ENEMY))
	for f in _flashes:
		_draw_flash(f)
	for p in _popups:
		_draw_popup(p)


func _center_for(side: int) -> Vector2:
	var mid := get_viewport_rect().size / 2.0
	var dir := Vector2.LEFT if side == Battle.Allegiance.PLAYER else Vector2.RIGHT
	return mid + dir * (battle.distance_m * PX_PER_M / 2.0)


func _draw_regiment(reg: Regiment, color: Color, center: Vector2) -> void:
	var body_color := color.darkened(0.6) if reg.routed else color
	var step := SLOT + Vector2(GAP, GAP)
	var ranks := int(ceil(float(reg.stats.starting_soldiers) / float(FILES)))
	# rank 0 is the front rank toward the enemy; files run perpendicular to facing.
	for i in reg.soldiers:
		var rank := i / FILES
		var file := i % FILES
		var along := ((ranks - 1) / 2.0 - float(rank)) * step.x * reg.facing.x
		var across := (float(file) - (FILES - 1) / 2.0) * step.y
		draw_rect(Rect2(center + Vector2(along, across) - SLOT / 2.0, SLOT), body_color)
	_draw_label(reg, center, ranks)


func _draw_label(reg: Regiment, center: Vector2, ranks: int) -> void:
	var font := ThemeDB.fallback_font
	var bar_w := 200.0
	var half_height := float(FILES - 1) / 2.0 * (SLOT.y + GAP)
	var bar_pos := Vector2(center.x - bar_w / 2.0, center.y - half_height - 26.0)
	draw_string(font, bar_pos + Vector2(0, -6),
			"%d/%d men   morale %d" % [reg.soldiers, reg.stats.starting_soldiers, maxi(0, roundi(reg.morale))],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.92, 0.92, 0.88))
	draw_rect(Rect2(bar_pos, Vector2(bar_w, 7.0)), Color(0, 0, 0, 0.55))
	var frac := clampf(reg.morale / reg.stats.morale_max, 0.0, 1.0)
	var bar_color := Color(0.25, 0.8, 0.35)
	if frac <= 0.6:
		bar_color = Color(0.9, 0.75, 0.2)
	if frac <= 0.35:
		bar_color = Color(0.9, 0.25, 0.2)
	draw_rect(Rect2(bar_pos, Vector2(bar_w * frac, 7.0)), bar_color)
	var status := "ROUTED"
	var status_color := Color(0.95, 0.35, 0.3)
	if not reg.routed:
		if reg.can_fire(battle.distance_m):
			status = "READY"
			status_color = Color(0.5, 0.9, 0.5)
		else:
			status = "reloading %.0f s" % reg.reload_left
			status_color = Color(0.95, 0.8, 0.4)
	draw_string(font, bar_pos + Vector2(0, 23), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, status_color)


func _draw_flash(f: Dictionary) -> void:
	var from := _center_for(f.side)
	var to := _center_for(Battle.Allegiance.ENEMY if f.side == Battle.Allegiance.PLAYER else Battle.Allegiance.PLAYER)
	var a := clampf(f.t / 0.12, 0.0, 1.0)
	draw_line(from, to, Color(1.0, 0.95, 0.6, a), 2.0)
	draw_rect(Rect2(to + Vector2(-7.0, -7.0), Vector2(14.0, 14.0)), Color(1.0, 1.0, 0.85, a))


func _draw_popup(p: Dictionary) -> void:
	var t := float(p.t)
	var a := clampf(t / 0.9, 0.0, 1.0)
	var rise := (0.9 - t) * 30.0
	draw_string(ThemeDB.fallback_font, p.pos + Vector2(0, -rise), str(p.text),
			HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(1.0, 0.75, 0.6, a))
