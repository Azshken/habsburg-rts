class_name BattleView
extends Node2D
## Placeholder view: reads Battle state and draws rectangles. Never contains sim rules.
## Owns mouse input (tasks 001/004): left-click selects; right-click is
## hold-to-aim — holding shows a destination rectangle at the cursor, and
## releasing the button executes the march. Also draws the target-facing
## marker while a Shift+Q/E turn step is aimed.

const PX_PER_M := 2.0

# Line formation of soldier slots: FILES across, as many ranks as the regiment needs.
const FILES := 30
const SLOT := Vector2(4.0, 10.0)
const GAP := 2.0

var battle: Battle

var _selected := false
var _aiming_march := false
var _aim_pos := Vector2.ZERO
var _flashes: Array[Dictionary] = []  # {side, t}
var _popups: Array[Dictionary] = []   # {pos, text, t}


func add_events(events: Array[VolleyEvent]) -> void:
	for e in events:
		_flashes.append({"side": e.side, "t": 0.12})
		var target_side := Battle.Allegiance.ENEMY if e.side == Battle.Allegiance.PLAYER else Battle.Allegiance.PLAYER
		_popups.append({"pos": _center_for(target_side) + Vector2(0, -150), "text": "-%d hits" % e.hits, "t": 0.9})


func _unhandled_input(event: InputEvent) -> void:
	if battle == null or not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		_selected = _selection_rect(battle.player).has_point(mb.position)
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		if mb.pressed:
			if _selected:
				_aiming_march = true
				_aim_pos = _to_world(mb.position)
		elif _aiming_march:
			_aiming_march = false
			battle.order_player_move(_aim_pos)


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
	_draw_regiment(battle.player, Color(0.33, 0.55, 0.92))
	_draw_regiment(battle.enemy, Color(0.88, 0.36, 0.28))
	if _selected:
		_draw_selection(battle.player)
	if battle.player.marching:
		_draw_move_target(_to_screen(battle.player.move_target))
	if _aiming_march:
		_draw_footprint(_to_screen(_aim_pos), battle.player.facing.angle(), Color(0.95, 0.85, 0.35))
	if battle.player.aiming_turn:
		_draw_footprint(_to_screen(battle.player.pos), battle.player.aim_turn_facing.angle(), Color(0.55, 0.95, 0.6))
	for f in _flashes:
		_draw_flash(f)
	for p in _popups:
		_draw_popup(p)


func _to_screen(pos_m: Vector2) -> Vector2:
	return get_viewport_rect().size / 2.0 + pos_m * PX_PER_M


func _to_world(px: Vector2) -> Vector2:
	return (px - get_viewport_rect().size / 2.0) / PX_PER_M


func _center_for(side: int) -> Vector2:
	var reg: Regiment = battle.player if side == Battle.Allegiance.PLAYER else battle.enemy
	return _to_screen(reg.pos)


## Axis-aligned box around a regiment's drawn formation, for selection and outline.
func _selection_rect(reg: Regiment) -> Rect2:
	var center := _to_screen(reg.pos)
	var step := SLOT + Vector2(GAP, GAP)
	var ranks := int(ceil(float(reg.stats.starting_soldiers) / float(FILES)))
	var along_half := float(ranks) * step.x / 2.0 + 8.0
	var across_half := float(FILES - 1) / 2.0 * step.y + 8.0
	var facing := reg.facing.normalized()
	var across_dir := Vector2(-facing.y, facing.x)
	var min_px := center
	var max_px := center
	for a in [facing * along_half, -facing * along_half]:
		for b in [across_dir * across_half, -across_dir * across_half]:
			var corner: Vector2 = center + a + b
			min_px = Vector2(minf(min_px.x, corner.x), minf(min_px.y, corner.y))
			max_px = Vector2(maxf(max_px.x, corner.x), maxf(max_px.y, corner.y))
	return Rect2(min_px, max_px - min_px)


func _draw_selection(reg: Regiment) -> void:
	draw_rect(_selection_rect(reg), Color(0.45, 0.85, 1.0, 0.9), false, 2.0)


## Small cross where a march order points.
func _draw_move_target(px: Vector2) -> void:
	var c := Color(0.95, 0.85, 0.35)
	draw_line(px + Vector2(-9.0, 0.0), px + Vector2(9.0, 0.0), c, 2.0)
	draw_line(px + Vector2(0.0, -9.0), px + Vector2(0.0, 9.0), c, 2.0)


## Formation-sized rectangle outline centered at px, rotated to angle: used
## for the hold-to-aim destination and the aimed turn-step marker.
func _draw_footprint(center_px: Vector2, angle: float, color: Color) -> void:
	var step := SLOT + Vector2(GAP, GAP)
	var ranks := int(ceil(float(battle.player.soldiers) / float(FILES)))
	var along := float(ranks) * step.x + 8.0
	var across := float(FILES - 1) * step.y + 8.0
	draw_set_transform(center_px, angle, Vector2.ONE)
	draw_rect(Rect2(-along / 2.0, -across / 2.0, along, across), color, false, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_regiment(reg: Regiment, color: Color) -> void:
	var center := _to_screen(reg.pos)
	var body_color := color.darkened(0.6) if reg.routed else color
	var step := SLOT + Vector2(GAP, GAP)
	var ranks := int(ceil(float(reg.stats.starting_soldiers) / float(FILES)))
	var across_dir := Vector2(-reg.facing.y, reg.facing.x)
	# rank 0 is the front rank along facing; files run perpendicular to it.
	for i in reg.soldiers:
		var rank := i / FILES
		var file := i % FILES
		var along := ((ranks - 1) / 2.0 - float(rank)) * step.x
		var across := (float(file) - (FILES - 1) / 2.0) * step.y
		var slot_center := center + reg.facing * along + across_dir * across
		draw_rect(Rect2(slot_center - SLOT / 2.0, SLOT), body_color)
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
		if reg.about_face_left > 0.0:
			status = "ABOUT-FACE %.1f s" % reg.about_face_left
			status_color = Color(0.85, 0.6, 0.95)
		elif reg.marching:
			status = "MARCHING"
			status_color = Color(0.55, 0.8, 0.95)
		elif reg.can_fire(battle.distance_m):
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
