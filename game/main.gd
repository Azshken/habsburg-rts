extends Node
## Glue only: owns the Battle, routes input, drives view and HUD.

var _battle: Battle
var _view: BattleView
var _hud: Hud

## Last keyboard input sent to the sim (task 004), so held keys are sent once
## and keep working while held without re-cancelling a fresh march every frame.
var _sent_move := Vector2.ZERO
var _sent_turn := 0.0
## Last polled key states, for Shift+Q/E aim edges (press starts the aim,
## Shift release executes it).
var _prev_q := false
var _prev_e := false
var _prev_shift := false


func _ready() -> void:
	_view = BattleView.new()
	add_child(_view)
	_hud = Hud.new()
	add_child(_hud)
	_restart()


func _restart() -> void:
	_battle = Battle.make()
	_setup_villages(_battle)
	_view.battle = _battle
	_sent_move = Vector2.ZERO
	_sent_turn = 0.0
	_prev_q = false
	_prev_e = false
	_prev_shift = false


## Task 009: the scenario starts with three neutral villages spread between
## the two armies. Each keeps a militia garrison; capture follows the
## GAME_MECHANICS "Villages and economy" rules in sim/village.gd.
func _setup_villages(b: Battle) -> void:
	var militia_stats := preload("res://game/data/militia.tres") as UnitStats
	var rules := preload("res://game/data/capture_rules.tres") as CaptureRules
	var spots: Array[Vector2] = [Vector2(0.0, -70.0), Vector2.ZERO, Vector2(0.0, 70.0)]
	for spot in spots:
		b.add_village(Village.make(spot, militia_stats, rules.capture_radius_m, rules.capture_hold_s))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if event.pressed:
					_battle.player_volley()
			KEY_R:
				if event.pressed:
					_battle.player_about_face()
			KEY_BACKSPACE:
				if event.pressed:
					_restart()
			KEY_X:
				if event.pressed:
					_battle.player_stop()
			KEY_V:
				if event.pressed:
					_battle.player_recruit()


func _process(delta: float) -> void:
	_poll_move_keys()
	_poll_turn_keys()
	_battle.step(delta)
	_view.add_events(_battle.drain_events())
	_hud.refresh(_battle)


## WASD: send movement only when it changes. A held key keeps moving while
## held; a new press cancels an active march (sim rule), a held-and-already-
## sent key does not.
func _poll_move_keys() -> void:
	var fwd := float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S))
	var side := float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	var move := Vector2(side, fwd)
	if move == _sent_move:
		return
	_sent_move = move
	_battle.player_key_move(fwd, side)


## Q/E: plain hold rotates smoothly at the data/ turn rate. Shift+Q/E instead
## aims a small turn step (marker in the view); it executes when Shift is
## released. Polling (not key events) so any press order works.
func _poll_turn_keys() -> void:
	var shift := Input.is_key_pressed(KEY_SHIFT)
	var q := Input.is_key_pressed(KEY_Q)
	var e := Input.is_key_pressed(KEY_E)
	var turn := 0.0
	if not shift:
		turn = float(e) - float(q)
	if turn != _sent_turn:
		_sent_turn = turn
		_battle.player_turn_hold(turn)
	if shift and q and not _prev_q:
		_battle.player_aim_turn(true)
	elif shift and e and not _prev_e:
		_battle.player_aim_turn(false)
	if _prev_shift and not shift:
		_battle.player_execute_aim()
	_prev_q = q
	_prev_e = e
	_prev_shift = shift
