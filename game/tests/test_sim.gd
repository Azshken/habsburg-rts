extends SceneTree
## Headless tests for sim/ rules (SKILL.md: "add a test for every sim/ rule").
## Run: godot --headless --path . --script res://game/tests/test_sim.gd

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_test_hit_formula()
	_test_morale_and_rout()
	_test_reload_gate()
	_test_range_gate()
	_test_hold_fire_loses()
	_test_fire_back_wins()
	if _failures == 0:
		print("PASS: %d checks, 0 failures" % _checks)
		quit(0)
	else:
		printerr("FAIL: %d of %d checks failed" % [_failures, _checks])
		quit(1)


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("  FAIL: " + msg)


func _stats() -> UnitStats:
	return preload("res://game/data/line_infantry.tres") as UnitStats


func _test_hit_formula() -> void:
	# 100 m: accuracy = 0.5 * (1 - 100/200) = 0.25 -> hits = int(120 * 0.25 * U(0.7,1.3)) = [21, 39]
	var b := Battle.make(100.0)
	for i in 200:
		b.player.reload_left = 0.0
		b.player.soldiers = 120
		b.enemy.soldiers = 120
		b.enemy.morale = 100.0
		b.enemy.routed = false
		var hits := b.player.fire_volley(b.enemy, 100.0, b.rng)
		_check(hits >= 21 and hits <= 39, "hits %d outside [21, 39] at 100 m" % hits)
	# bookkeeping: soldiers and morale drop exactly by the hits
	var b2 := Battle.make(100.0)
	var h := b2.player.fire_volley(b2.enemy, 100.0, b2.rng)
	_check(b2.enemy.soldiers == 120 - h, "soldiers dropped by hits")
	_check(is_equal_approx(b2.enemy.morale, 100.0 - h * 1.5), "morale dropped by hits * 1.5")


func _test_morale_and_rout() -> void:
	var r := Regiment.create(_stats(), Vector2.RIGHT)
	r.apply_hits(20)
	_check(is_equal_approx(r.morale, 70.0), "20 hits cost 30 morale")
	r.morale = 31.0
	r.apply_hits(1)
	_check(r.morale <= 30.0, "morale fell to the rout threshold")
	_check(r.routed, "regiment routs at morale <= 30")


func _test_reload_gate() -> void:
	var b := Battle.make()
	_check(b.player.can_fire(160.0), "ready at battle start")
	b.player.fire_volley(b.enemy, 160.0, b.rng)
	_check(not b.player.can_fire(160.0), "cannot fire while reloading")
	b.player.tick(14.9)
	_check(not b.player.can_fire(160.0), "still reloading after 14.9 s")
	b.player.tick(0.2)
	_check(b.player.can_fire(160.0), "ready again after the full reload")


func _test_range_gate() -> void:
	var b := Battle.make()
	_check(not b.player.can_fire(200.5), "out of range past 200 m")
	_check(b.player.fire_volley(b.enemy, 250.0, b.rng) == 0, "volley past range does nothing")
	_check(b.player.reload_left == 0.0, "no reload started when out of range")


func _test_hold_fire_loses() -> void:
	var b := Battle.make()
	var t := 0.0
	while not b.over and t < 180.0:
		b.step(Battle.TICK)
		t += Battle.TICK
	_check(b.over, "battle ends without player fire")
	_check(b.winner == Battle.Allegiance.ENEMY, "holding fire loses")
	_check(b.player.routed, "blue routed after sustained fire")


func _test_fire_back_wins() -> void:
	var b := Battle.make()
	var t := 0.0
	while not b.over and t < 180.0:
		if b.player.can_fire(b.distance_m):
			b.player_volley()
		b.step(Battle.TICK)
		t += Battle.TICK
	_check(b.over, "battle ends when blue fires back")
	_check(b.winner == Battle.Allegiance.PLAYER, "firing back within red's first 5 s wins")
