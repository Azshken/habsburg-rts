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
	_test_key_step_and_sidestep()
	_test_key_move_cancels_march_and_back()
	_test_aim_turn_step()
	_test_about_face()
	_test_turn_hold_smooth()
	_test_x_stop()
	_test_key_commands_routed_and_routed_gate()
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


func _test_key_step_and_sidestep() -> void:
	var s := _stats()
	var step := s.march_speed_mps * Battle.TICK
	var r := Regiment.create(s, Vector2.RIGHT)
	r.set_key_move(1.0, 0.0)  # W: step forward along facing
	r.tick(Battle.TICK)
	_check(r.pos.distance_to(Vector2(step, 0.0)) < 0.001, "W steps forward along facing")
	r.set_key_move(-1.0, 0.0)  # S: step back
	r.tick(Battle.TICK)
	_check(r.pos.distance_to(Vector2.ZERO) < 0.001, "S steps back to the start")
	r.set_key_move(0.0, 1.0)  # D: sidestep right = perpendicular to facing
	r.tick(Battle.TICK)
	_check(r.pos.distance_to(Vector2(0.0, step)) < 0.001, "D sidesteps right of facing")
	r.set_key_move(0.0, -1.0)  # A: sidestep left
	r.tick(Battle.TICK)
	_check(r.pos.distance_to(Vector2.ZERO) < 0.001, "A sidesteps back left")
	# relative to facing: facing UP, W steps up (negative y)
	var r2 := Regiment.create(s, Vector2.UP)
	r2.set_key_move(1.0, 0.0)
	r2.tick(Battle.TICK)
	_check(r2.pos.distance_to(Vector2(0.0, -step)) < 0.001, "W is relative to facing (UP)")
	# diagonal input does not exceed the march speed
	var r3 := Regiment.create(s, Vector2.RIGHT)
	r3.set_key_move(1.0, 1.0)
	r3.tick(Battle.TICK)
	_check(is_equal_approx(r3.pos.length(), step), "diagonal key input normalizes to march speed")


func _test_key_move_cancels_march_and_back() -> void:
	var r := Regiment.create(_stats(), Vector2.RIGHT)
	r.issue_move(Vector2(50.0, 0.0))
	_check(r.marching, "march order issued")
	r.set_key_move(1.0, 0.0)
	_check(not r.marching, "a WASD press cancels the march")
	_check(r.key_move != Vector2.ZERO, "key movement stays active while held")
	# a new march order cancels held keyboard control
	r.set_key_move(0.0, 1.0)
	r.issue_move(Vector2(60.0, 0.0))
	_check(r.marching and r.key_move == Vector2.ZERO, "a march order cancels held keys")
	# zero input clears keys but never cancels a march
	r.issue_move(Vector2(60.0, 0.0))
	r.set_key_move(0.0, 0.0)
	_check(r.marching and r.key_move == Vector2.ZERO, "zero key input does not cancel a march")


func _test_aim_turn_step() -> void:
	var s := _stats()
	_check(is_equal_approx(s.aim_turn_step_deg, 22.5), "aim step comes from data/ (22.5°)")
	_check(is_equal_approx(s.turn_rate_deg_per_s, 10.0), "turn rate from data/ is 10°/s")
	var r := Regiment.create(s, Vector2.RIGHT)
	var expected := Vector2.RIGHT.rotated(deg_to_rad(-s.aim_turn_step_deg))
	r.aim_turn(true)  # Shift+Q: aim a step left
	_check(r.aiming_turn, "Shift+Q arms an aim")
	_check(r.aim_turn_facing.distance_to(expected) < 0.001, "aim marker is one step left of facing")
	_check(r.facing == Vector2.RIGHT, "aiming alone does not turn the regiment")
	# presses accumulate onto the running aim target: Q subtracts, E adds
	r.aim_turn(true)
	_check(r.aim_turn_facing.distance_to(Vector2.RIGHT.rotated(deg_to_rad(-2.0 * s.aim_turn_step_deg))) < 0.001, \
			"a second Shift+Q press accumulates another step")
	r.aim_turn(false)
	_check(r.aim_turn_facing.distance_to(expected) < 0.001, "Shift+E deducts a step back")
	r.execute_aim_turn()  # Shift release
	_check(not r.aiming_turn and r.turning_to, "release executes the aim")
	_check(r.turn_target.distance_to(expected) < 0.001, "the regiment turns toward the marker")
	r.tick(Battle.TICK)
	var turned := deg_to_rad(s.turn_rate_deg_per_s) * Battle.TICK
	_check(is_equal_approx(r.facing.angle(), -turned), "rotates toward the marker at the data/ turn rate")
	for i in 100:
		r.tick(Battle.TICK)
	_check(not r.turning_to and r.facing.distance_to(expected) < 0.001, "the aimed step completes and stops")
	# executing a turn cancels an active march; aiming alone does not
	r.issue_move(Vector2(50.0, 0.0))
	r.aim_turn(false)
	_check(r.marching, "aiming alone does not cancel a march")
	r.execute_aim_turn()
	_check(not r.marching, "executing an aim cancels the march")
	# cancel clears a pending aim without turning (finish the step first)
	for i in 200:
		if not r.turning_to:
			break
		r.tick(Battle.TICK)
	r.aim_turn(true)
	r.cancel_aim_turn()
	_check(not r.aiming_turn and not r.turning_to, "cancel clears a pending aim")


func _test_about_face() -> void:
	var s := _stats()
	_check(is_equal_approx(s.about_face_delay_s, 1.0), "about-face delay comes from data/ (~1 s)")
	var r := Regiment.create(s, Vector2.RIGHT)
	r.issue_move(Vector2(50.0, 0.0))
	r.about_face()
	_check(r.about_face_left > 0.0, "about-face starts a wind-up")
	_check(not r.marching, "about-face cancels the march")
	var t := 0.0
	var facing_held := true
	while r.about_face_left > 0.0 and t < 5.0:
		if r.facing != Vector2.RIGHT:
			facing_held = false
		r.tick(Battle.TICK)
		t += Battle.TICK
	_check(facing_held, "facing holds during the wind-up")
	_check(r.pos == Vector2.ZERO, "the regiment turns in place where it stands")
	_check(t >= s.about_face_delay_s - Battle.TICK and t <= s.about_face_delay_s + Battle.TICK, \
			"the wind-up lasts about 1 s (%.2f s)" % t)
	_check(r.facing.distance_to(Vector2.LEFT) < 0.001, "facing reverses 180° after the wind-up")
	_check(r.about_face_left == 0.0, "the wind-up completes")
	# cannot fire during the wind-up; X cancels it
	var b := Battle.make()
	_check(b.player.can_fire(b.distance_m), "ready before the about-face")
	b.player_about_face()
	_check(not b.player.can_fire(b.distance_m), "cannot fire during the about-face wind-up")
	b.player_stop()
	_check(b.player.about_face_left == 0.0, "X cancels the about-face")
	# a routed regiment ignores it
	var r2 := Regiment.create(s, Vector2.RIGHT)
	r2.routed = true
	r2.about_face()
	_check(r2.about_face_left == 0.0, "routed regiment ignores about-face")


func _test_turn_hold_smooth() -> void:
	var s := _stats()
	var r := Regiment.create(s, Vector2.RIGHT)
	r.set_turn_hold(1.0)  # E held: rotate right (clockwise, positive angle)
	r.tick(Battle.TICK)
	var expected := deg_to_rad(s.turn_rate_deg_per_s) * Battle.TICK
	_check(is_equal_approx(r.facing.angle(), expected), "E hold rotates at the data/ turn rate")
	r.set_turn_hold(-1.0)  # Q held: rotate left
	r.tick(Battle.TICK)
	_check(is_equal_approx(r.facing.angle(), 0.0), "Q hold rotates back at the same rate")
	# holding a turn key cancels a march; releasing does not
	r.issue_move(Vector2(50.0, 0.0))
	r.set_turn_hold(1.0)
	_check(not r.marching, "a Q/E hold cancels the march")
	r.set_turn_hold(0.0)
	_check(r.turn_hold == 0.0, "releasing Q/E clears the hold")


func _test_x_stop() -> void:
	var r := Regiment.create(_stats(), Vector2.RIGHT)
	r.issue_move(Vector2(50.0, 0.0))
	r.stop()  # X
	_check(not r.marching, "X cancels the march")
	r.tick(Battle.TICK)
	_check(r.pos == Vector2.ZERO, "a stopped regiment does not move")
	r.set_key_move(1.0, 0.0)
	r.stop()
	_check(r.key_move == Vector2.ZERO, "X clears held key movement")
	r.set_turn_hold(1.0)
	r.stop()
	_check(r.turn_hold == 0.0, "X clears a held turn")
	r.aim_turn(true)
	r.execute_aim_turn()
	r.stop()
	_check(not r.turning_to and not r.aiming_turn, "X clears a pending or executing aim turn")


func _test_key_commands_routed_and_routed_gate() -> void:
	# Battle routes keyboard commands to the player regiment
	var b := Battle.make()
	b.player_key_move(1.0, 0.0)
	_check(b.player.key_move != Vector2.ZERO, "Battle routes key movement to the player")
	b.player_stop()
	_check(b.player.key_move == Vector2.ZERO, "Battle routes stop to the player")
	# a routed regiment cannot be controlled by keys
	var r := Regiment.create(_stats(), Vector2.RIGHT)
	r.routed = true
	r.set_key_move(1.0, 0.0)
	r.set_turn_hold(1.0)
	r.aim_turn(false)
	r.execute_aim_turn()
	r.about_face()
	_check(r.key_move == Vector2.ZERO and r.turn_hold == 0.0, "routed regiment ignores key commands")
	_check(not r.aiming_turn and not r.turning_to, "routed regiment ignores aim commands")
	_check(r.about_face_left == 0.0, "routed regiment ignores about-face")
	_check(r.facing == Vector2.RIGHT, "routed regiment does not turn")
	r.tick(Battle.TICK)
	_check(r.pos == Vector2.ZERO, "routed regiment does not move")
	# movement keys block firing; X restores it
	var b2 := Battle.make()
	_check(b2.player.can_fire(b2.distance_m), "ready before key movement")
	b2.player_key_move(1.0, 0.0)
	_check(not b2.player.can_fire(b2.distance_m), "cannot fire while key-moving")
	b2.player_stop()
	_check(b2.player.can_fire(b2.distance_m), "X restores the ability to fire")
