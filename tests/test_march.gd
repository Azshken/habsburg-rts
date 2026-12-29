extends SceneTree
## Headless tests for task 001: select and march. Movement rules live in sim/.
## Run: godot --headless --path . --script tests/test_march.gd

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_test_march_moves_and_arrives()
	_test_turns_toward_target()
	_test_marching_cannot_fire()
	_test_routed_cannot_march()
	_test_march_into_range_then_fire()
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


## Steps until the player halts, giving up after max_s. Returns elapsed seconds.
func _march_until_arrived(b: Battle, max_s: float = 200.0) -> float:
	var t := 0.0
	while b.player.marching and t < max_s and not b.over:
		b.step(Battle.TICK)
		t += Battle.TICK
	return t


func _test_march_moves_and_arrives() -> void:
	# Player starts at (-150, 0), enemy at (150, 0): 300 m apart.
	var b := Battle.make(300.0)
	_check(is_equal_approx(b.distance_m, 300.0), "battle starts 300 m apart")
	var target := Vector2(-100.0, 0.0)
	b.player.issue_move(target)
	_check(b.player.marching, "move order sets marching")
	var t := _march_until_arrived(b)
	# Rule-based: march time tracks distance / march speed from data/ (within
	# one arrival epsilon and a tick of quantization), so the check survives a
	# speed change in data/ instead of asserting the old 1.5 m/s constant.
	var speed := b.player.stats.march_speed_mps
	var expected_s := 50.0 / speed
	_check(t >= expected_s - Regiment.ARRIVE_EPSILON_M / speed - Battle.TICK \
			and t <= expected_s + Battle.TICK, \
			"marching 50 m takes about %.1f s at %.1f m/s (data/)" % [expected_s, speed])
	_check(not b.player.marching, "regiment halts on arrival")
	_check(b.player.pos.distance_to(target) <= Regiment.ARRIVE_EPSILON_M, "ends at the destination")
	_check(is_equal_approx(b.distance_m, 250.0), "distance to enemy closed to 250 m")


func _test_turns_toward_target() -> void:
	var b := Battle.make(300.0)
	var dir := Vector2(0.0, -1.0)
	b.player.issue_move(b.player.pos + dir * 100.0)
	var elapsed := 0.0
	for i in 5:  # a quarter second of turning (step() clamps deltas > 0.25 s)
		b.step(Battle.TICK)
		elapsed += Battle.TICK
	var angle := absf(b.player.facing.angle_to(dir))
	_check(b.player.marching, "still marching after 0.25 s")
	# turned exactly turn_rate * elapsed toward the target (data/ turn rate)
	var turned := deg_to_rad(b.player.stats.turn_rate_deg_per_s) * elapsed
	_check(is_equal_approx(angle, deg_to_rad(90.0) - turned), \
			"facing turned toward the target at the data/ turn rate (%.0f deg off)" % rad_to_deg(angle))
	_check(b.player.facing.y < 0.0, "facing points toward the target side")
	_check(b.player.pos.y < 0.0, "regiment started advancing toward -y")


func _test_marching_cannot_fire() -> void:
	var b := Battle.make(100.0)
	_check(b.player.can_fire(b.distance_m), "ready before the move order")
	b.player.issue_move(Vector2(-50.0, 60.0))
	_check(not b.player.can_fire(b.distance_m), "marching regiment cannot fire")
	_check(b.player.fire_volley(b.enemy, b.distance_m, b.rng) == 0, "volley while marching does nothing")
	_check(b.player.reload_left == 0.0, "no reload started while marching")
	b.player_volley()
	_check(b.pending_events.is_empty(), "no volley event while marching")


func _test_routed_cannot_march() -> void:
	var r := Regiment.create(_stats(), Vector2.RIGHT)
	r.routed = true
	r.issue_move(Vector2(100.0, 0.0))
	_check(not r.marching, "routed regiments ignore move orders")
	r.tick(1.0)
	_check(r.pos == Vector2.ZERO, "routed regiment holds position")


func _test_march_into_range_then_fire() -> void:
	# The task 001 scenario: out of range at 300 m, march in, halt, fire.
	var b := Battle.make(300.0)
	_check(not b.player.can_fire(b.distance_m), "out of range at 300 m")
	b.player.issue_move(Vector2(-25.0, 0.0))
	_march_until_arrived(b)
	_check(not b.player.marching, "halted inside range")
	_check(b.distance_m <= b.player.stats.max_range_m, "halted within 200 m range")
	b.drain_events()  # discard the volleys red landed during the march
	b.player_volley()
	_check(b.pending_events.size() == 1, "Space volley queued after marching into range")
	_check(b.pending_events[0].side == Battle.Allegiance.PLAYER, "the volley is the player's")
	_check(b.enemy.soldiers < 120, "enemy took hits")
