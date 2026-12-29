extends Node
## Glue only: owns the Battle, routes input, drives view and HUD.

var _battle: Battle
var _view: BattleView
var _hud: Hud


func _ready() -> void:
	_view = BattleView.new()
	add_child(_view)
	_hud = Hud.new()
	add_child(_hud)
	_restart()


func _restart() -> void:
	_battle = Battle.make()
	_view.battle = _battle


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_battle.player_volley()
			KEY_R:
				_restart()


func _process(delta: float) -> void:
	_battle.step(delta)
	_view.add_events(_battle.drain_events())
	_hud.refresh(_battle)
