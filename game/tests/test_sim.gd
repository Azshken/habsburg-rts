extends SceneTree
## Headless tests for sim/ rules (SKILL.md: "add a test for every sim/ rule").
## Run: godot --headless --path . --script res://game/tests/test_sim.gd

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_test_hit_formula()
	_test_morale_max_formula()
	_test_morale_and_rout()
	_test_drain_front_flank_rear()
	_test_regen_caps_at_max()
	_test_rally()
	_test_end_conditions()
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
	_test_formation_change()
	_test_square_cannot_move()
	_test_stand_ground()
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
		b.enemy.morale = b.enemy.morale_max()
		b.enemy.routed = false
		var hits := b.player.fire_volley(b.enemy, 100.0, b.rng)
		_check(hits >= 21 and hits <= 39, "hits %d outside [21, 39] at 100 m" % hits)
	# bookkeeping: soldiers and morale drop exactly by the hits (front attack)
	var b2 := Battle.make(100.0)
	var before := b2.enemy.morale
	var h := b2.player.fire_volley(b2.enemy, 100.0, b2.rng)
	_check(b2.enemy.soldiers == 120 - h, "soldiers dropped by hits")
	_check(is_equal_approx(b2.enemy.morale, before - h * _stats().morale_per_hit), \
			"front drain is hits * morale_per_hit (1.25)")


## Task 005: the morale maximum formula — base 65, +10 per living command
## figure, +1 per 5 kills — and the data/ numbers behind it.
func _test_morale_max_formula() -> void:
	var s := _stats()
	_check(is_equal_approx(s.morale_base, 65.0), "base morale is 65 (data/)")
	_check(is_equal_approx(s.command_figure_morale, 10.0), "command figure bonus is 10 (data/)")
	_check(is_equal_approx(s.kill_morale_bonus, 1.0), "kill bonus is 1 (data/)")
	_check(s.kills_per_morale_bonus == 5, "kill bonus needs 5 kills (data/)")
	_check(is_equal_approx(s.morale_per_hit, 1.25), "drain is 1.25 per hit (data/)")
	_check(is_equal_approx(s.flank_rear_morale_mult, 1.5), "flank/rear multiplier is 1.5 (data/)")
	_check(is_equal_approx(s.rout_morale, 30.0), "rout at 30 (data/)")
	_check(is_equal_approx(s.rally_delay_s, 20.0), "rally needs 20 s out of range (data/)")
	_check(is_equal_approx(s.rally_morale, 40.0), "rally returns at 40 (data/)")
	var r := Regiment.create(s, Vector2.RIGHT)
	_check(r.command_figures == 3, "the three command figures start alive")
	_check(is_equal_approx(r.morale_max(), 65.0 + 30.0), "max = base + command figure bonuses")
	_check(is_equal_approx(r.morale, r.morale_max()), "the regiment starts at its maximum")
	r.kills = 10
	_check(is_equal_approx(r.morale_max(), 97.0), "+1 max per 5 kills")
	r.kills = 4
	_check(is_equal_approx(r.morale_max(), 95.0), "4 kills give no bonus yet")
	r.command_figures = 1
	_check(is_equal_approx(r.morale_max(), 65.0 + 10.0), "losing figures lowers the max")


## Rout threshold (task 005): morale at or below 30 breaks the regiment.
func _test_morale_and_rout() -> void:
	var s := _stats()
	var r := Regiment.create(s, Vector2.RIGHT)
	r.apply_hits(20)
	_check(is_equal_approx(r.morale, r.morale_max() - 20.0 * s.morale_per_hit), \
			"20 front hits cost hits * 1.25 morale")
	r.morale = 31.0
	r.apply_hits(1)
	_check(r.morale <= 30.0, "morale fell to the rout threshold")
	_check(r.routed, "regiment routs at morale <= 30")


## Task 005: attack drain — 1.25 per hit, x1.5 from flank or rear, judged by
## geometry (the target's facing versus the direction to the attacker).
func _test_drain_front_flank_rear() -> void:
	var s := _stats()
	var a := Regiment.create(s, Vector2.RIGHT)
	a.pos = Vector2(-100.0, 0.0)
	var t := Regiment.create(s, Vector2.LEFT)
	t.pos = Vector2.ZERO
	_check(not t.is_flank_or_rear(a), "attacker head-on is a front attack")
	# 30 degrees off the front still counts as front (the cone is 60 degrees)
	t.facing = Vector2.LEFT.rotated(deg_to_rad(-30.0))
	_check(not t.is_flank_or_rear(a), "within the 60-degree frontal cone counts as front")
	t.facing = Vector2.UP
	_check(t.is_flank_or_rear(a), "attack from the side is flank or rear")
	t.facing = Vector2.RIGHT
	_check(t.is_flank_or_rear(a), "attack from behind is flank or rear")
	# Drain scales with the side hit: front costs hits * 1.25, flank/rear * 1.5 again.
	for facing in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT]:
		var att := Regiment.create(s, Vector2.RIGHT)
		att.pos = Vector2(-100.0, 0.0)
		var tgt := Regiment.create(s, facing)
		tgt.pos = Vector2.ZERO
		var before := tgt.morale
		var hits := att.fire_volley(tgt, 100.0, RandomNumberGenerator.new())
		var mult := s.flank_rear_morale_mult if tgt.is_flank_or_rear(att) else 1.0
		_check(hits > 0, "volley lands at 100 m")
		_check(is_equal_approx(tgt.morale, before - hits * s.morale_per_hit * mult), \
				"drain vs facing %s: %d hits cost %.2f morale" % [facing, hits, hits * s.morale_per_hit * mult])
		_check(att.kills == hits, "the attacker's kill count rises by the hits")


## Task 005: morale regenerates up to the maximum, never above; a routed
## regiment does not recover on its own.
func _test_regen_caps_at_max() -> void:
	var s := _stats()
	var r := Regiment.create(s, Vector2.RIGHT)
	r.morale = 50.0
	for i in 200:  # 10 s of fixed ticks
		r.tick(Battle.TICK)
	_check(is_equal_approx(r.morale, 50.0 + s.morale_regen_per_s * 10.0), \
			"regen adds the data/ rate per second")
	var capped := true
	for i in 2000:  # long enough to reach the max and keep trying past it
		r.tick(Battle.TICK)
		if r.morale > r.morale_max():
			capped = false
	_check(capped, "regen never goes above the maximum")
	_check(is_equal_approx(r.morale, r.morale_max()), "regen reaches the maximum")
	# the maximum is dynamic: kills raise the ceiling regen aims at
	r.kills = 5
	_check(is_equal_approx(r.morale, r.morale_max() - 1.0), "the old ceiling was one below the new max")
	for i in 200:  # 10 s of fixed ticks
		r.tick(Battle.TICK)
	_check(is_equal_approx(r.morale, r.morale_max()), "regen climbs to the kill-boosted max")
	# a routed regiment does not regen
	var r2 := Regiment.create(s, Vector2.RIGHT)
	r2.routed = true
	r2.morale = 20.0
	r2.tick(5.0)
	_check(is_equal_approx(r2.morale, 20.0), "a routed regiment does not regen")


## Task 005: rout does not end the battle; out of enemy range for 20 s the
## regiment rallies back at 40 and can be controlled again.
func _test_rally() -> void:
	var s := _stats()
	var b := Battle.make(160.0)
	b.player.apply_hits(60)
	_check(b.player.routed, "sustained fire routes the regiment")
	_check(not b.over, "a rout alone does not end the battle")
	# Move red far away, out of range: the rally timer runs.
	b.enemy.pos = Vector2(800.0, 0.0)
	var t := 0.0
	while b.player.routed and t < 30.0:
		b.step(Battle.TICK)
		t += Battle.TICK
	_check(not b.player.routed, "out of enemy range for 20 s the regiment rallies")
	_check(is_equal_approx(b.player.morale, s.rally_morale), "a rallied regiment returns with 40")
	_check(t >= s.rally_delay_s - Battle.TICK and t <= s.rally_delay_s + Battle.TICK, \
			"the rally takes 20 s (%.2f s)" % t)
	# A rallied regiment can be controlled again.
	b.order_player_move(Vector2(-700.0, 0.0))
	_check(b.player.marching, "after rallying the regiment takes orders again")
	b.player.stop()
	# Coming back into enemy range resets the rally timer.
	b.player.apply_hits(20)
	_check(b.player.routed, "routed again")
	b.enemy.pos = Vector2(110.0, 0.0)  # 190 m away: inside the 200 m range
	for i in 40:  # 2 s: red stays in range, so the timer never accumulates
		b.step(Battle.TICK)
	_check(b.player.routed and b.player.out_of_range_s == 0.0, \
			"enemy range resets the rally timer")
	_check(not b.over, "one routed regiment still does not end the battle")


## Task 005 end condition: destruction ends the battle; a mutual break (both
## routed at once) ends it as a draw.
func _test_end_conditions() -> void:
	var b := Battle.make()
	b.enemy.soldiers = 0
	b.step(Battle.TICK)
	_check(b.over, "destroying a regiment ends the battle")
	_check(b.winner == Battle.Allegiance.PLAYER, "the side that destroyed the enemy wins")
	var b2 := Battle.make()
	b2.player.routed = true
	b2.enemy.routed = true
	b2.step(Battle.TICK)
	_check(b2.over, "both regiments routed ends the battle")
	_check(b2.winner == Battle.Allegiance.NONE, "a mutual break is a draw")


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
	while not b.over and t < 400.0:
		b.step(Battle.TICK)
		t += Battle.TICK
	_check(b.over, "battle ends without player fire")
	_check(b.winner == Battle.Allegiance.ENEMY, "holding fire loses")
	_check(b.player.routed or b.player.is_destroyed(), "blue broken after sustained fire")


func _test_fire_back_wins() -> void:
	var b := Battle.make()
	var t := 0.0
	while not b.over and t < 400.0:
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


## Task 006: formation changes take 4 s and confer no bonus while changing.
func _test_formation_change() -> void:
	var s := _stats()
	_check(is_equal_approx(s.formation_change_s, 4.0), "formation change is 4 s (data/)")
	_check(s.column_march_speed_multiplier > 1.0, "column marches faster (data/)")
	var r := Regiment.create(s, Vector2.RIGHT)
	_check(r.formation == Regiment.Formation.LINE, "regiments start in line")
	r.change_formation(Regiment.Formation.COLUMN)
	_check(r.pending_formation == Regiment.Formation.COLUMN, "column change is pending")
	_check(r.formation == Regiment.Formation.LINE, "the old shape stays active while changing")
	_check(is_equal_approx(r.formation_change_left, s.formation_change_s), "the change timer starts at 4 s")
	r.issue_move(Vector2(100.0, 0.0))
	r.tick(Battle.TICK)
	_check(is_equal_approx(r.pos.x, s.march_speed_mps * Battle.TICK), \
			"no column speed bonus while changing")
	for i in 78:
		r.tick(Battle.TICK)
	_check(r.is_changing_formation() and r.formation == Regiment.Formation.LINE, \
			"still changing after 3.95 s")
	r.tick(Battle.TICK)
	_check(not r.is_changing_formation() and r.formation == Regiment.Formation.COLUMN, \
			"column forms after the full 4 s")
	_check(is_equal_approx(r.current_march_speed_mps(), \
			s.march_speed_mps * s.column_march_speed_multiplier), \
			"settled column uses the data/ speed multiplier")
	# Changing away from column also removes the bonus until the change ends.
	var r2 := Regiment.create(s, Vector2.RIGHT)
	r2.change_formation(Regiment.Formation.COLUMN)
	for i in 80:
		r2.tick(Battle.TICK)
	r2.change_formation(Regiment.Formation.LINE)
	r2.issue_move(Vector2(100.0, 0.0))
	r2.tick(Battle.TICK)
	_check(is_equal_approx(r2.pos.x, s.march_speed_mps * Battle.TICK), \
			"no column bonus while changing back to line")


## Task 006: square cannot move. March orders are ignored and held keyboard
## movement is halted.
func _test_square_cannot_move() -> void:
	var r := Regiment.create(_stats(), Vector2.RIGHT)
	r.issue_move(Vector2(50.0, 0.0))
	r.change_formation(Regiment.Formation.SQUARE)
	_check(not r.marching, "ordering square halts an active march")
	for i in 80:
		r.tick(Battle.TICK)
	_check(r.formation == Regiment.Formation.SQUARE, "square forms after 4 s")
	r.issue_move(Vector2(100.0, 0.0))
	_check(not r.marching, "a march order is ignored in square")
	r.tick(Battle.TICK)
	_check(r.pos == Vector2.ZERO, "an ignored march order does not move square")
	r.set_key_move(1.0, 0.0)
	_check(r.key_move == Vector2.ZERO, "keyboard movement is ignored in square")
	r.tick(Battle.TICK)
	_check(r.pos == Vector2.ZERO, "square does not move")
	var b := Battle.make()
	b.player.change_formation(Regiment.Formation.SQUARE)
	for i in 80:
		b.player.tick(Battle.TICK)
	b.order_player_move(Vector2(-700.0, 0.0))
	_check(not b.player.marching, "Battle routes a square march order and it is ignored")


## Task 006: stand-ground timers start after the data/ idle time and cut morale
## loss by 25%. Moving or ordering resets the timer; column does not gain it.
func _test_stand_ground() -> void:
	var s := _stats()
	_check(is_equal_approx(s.stand_ground_line_idle_s, 60.0), "line stand-ground timer is 60 s (data/)")
	_check(is_equal_approx(s.stand_ground_square_idle_s, 5.0), "square stand-ground timer is 5 s (data/)")
	_check(is_equal_approx(s.stand_ground_morale_reduction, 0.25), "stand-ground cuts morale loss 25% (data/)")
	var line := Regiment.create(s, Vector2.RIGHT)
	for i in 1199:
		line.tick(Battle.TICK)
	_check(not line.stand_ground_active and line.idle_s < s.stand_ground_line_idle_s, \
			"line stand-ground has not started before 60 s")
	line.tick(Battle.TICK)
	_check(line.stand_ground_active, "line stand-ground starts at 60 s")
	line.set_key_move(1.0, 0.0)
	_check(not line.stand_ground_active and line.idle_s == 0.0, \
			"moving resets the stand-ground timer")
	var square := Regiment.create(s, Vector2.RIGHT)
	square.change_formation(Regiment.Formation.SQUARE)
	for i in 179:
		square.tick(Battle.TICK)
	_check(square.formation == Regiment.Formation.SQUARE and not square.stand_ground_active, \
			"square stand-ground has not started after 4 s of change + 4.95 s idle")
	square.tick(Battle.TICK)
	_check(square.stand_ground_active, "square stand-ground starts after 5 s idle")
	var before := square.morale
	square.apply_hits(20)
	_check(is_equal_approx(before - square.morale, \
			20.0 * s.morale_per_hit * (1.0 - s.stand_ground_morale_reduction)), \
			"stand-ground cuts the morale loss from 20 hits by 25%")
	var column := Regiment.create(s, Vector2.RIGHT)
	column.change_formation(Regiment.Formation.COLUMN)
	for i in 1200:
		column.tick(Battle.TICK)
	_check(not column.stand_ground_active, "column does not gain stand-ground")
