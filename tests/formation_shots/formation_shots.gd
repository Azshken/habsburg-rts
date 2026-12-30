extends Node
## Task 008: screenshot harness for the visible re-form — line -> column ->
## square, each shown mid-move and in place. Red is parked (its reload pinned)
## so the sequence is not interrupted by combat; this only proves the visuals.
## Run: godot --path . res://tests/formation_shots/formation_shots.tscn

const SHOT_DIR := "res://tests/formation_shots/"
## Seconds a phase runs before the next order/shot.
const MID_MOVE_S := 2.0
## The re-form must also be past the 4 s change window for the in-place shots.
const SETTLED_S := 4.5


var _battle: Battle
var _view: BattleView
var _phase := 0
var _t := 0.0


func _ready() -> void:
	_battle = Battle.make(240.0)
	_view = BattleView.new()
	_view.battle = _battle
	add_child(_view)


func _process(delta: float) -> void:
	_t += delta
	_battle.enemy.reload_left = 999.0  # park red: formation shots, not a battle
	_battle.step(delta)
	match _phase:
		0:  # line, in place
			if _t >= 0.6:
				_shot("01_line_in_place")
				_battle.player_change_formation(Regiment.Formation.COLUMN)
				_next()
		1:  # soldiers running from line into column
			if _t >= MID_MOVE_S:
				_shot("02_line_to_column_mid_move")
				_next()
		2:  # column formed: wait for the re-form to finish
			if _t >= SETTLED_S and _battle.player.re_form_targets.is_empty():
				_shot("03_column_in_place")
				_battle.player_change_formation(Regiment.Formation.SQUARE)
				_next()
		3:  # soldiers running from column into the square
			if _t >= MID_MOVE_S:
				_shot("04_column_to_square_mid_move")
				_next()
		4:  # square formed: wait for the re-form to finish
			if _t >= SETTLED_S and _battle.player.re_form_targets.is_empty():
				_shot("05_square_in_place")
				# Casualties: the layout must adapt to the surviving count.
				_battle.player.apply_hits(40, 1.0)
				_next()
		5:  # survivors close ranks into the adapted square
			if _t >= 1.0:
				_shot("06_square_casualty_re_form")
				_next()
		6:  # depleted square in place
			if _t >= SETTLED_S and _battle.player.re_form_targets.is_empty():
				_shot("07_square_depleted_in_place")
				get_tree().quit()


func _next() -> void:
	_phase += 1
	_t = 0.0


func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(SHOT_DIR + name + ".png")
	print("saved ", SHOT_DIR + name + ".png")
