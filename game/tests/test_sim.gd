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
	_test_combat_state()
	_test_fire_hit_morale()
	_test_panic()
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
	_test_formation_slots()
	_test_re_form_no_teleport()
	_test_casualty_adaptation()
	_test_square_cannot_move()
	_test_stand_ground()
	_test_village_data()
	_test_village_setup()
	_test_capture_needs_cleared_militia()
	_test_capture_hold_then_owner_change()
	_test_capture_timer_pauses_and_resumes()
	_test_capture_other_side_resets()
	_test_capture_militia_recovery_resets()
	_test_capture_contested_both_sides()
	_test_capture_recapture_and_own_hold()
	_test_militia_fires_at_nearest_regiment()
	_test_militia_panic_flees_and_recovers()
	_test_economy_data()
	_test_starting_stockpiles()
	_test_village_production()
	_test_enemy_village_production()
	_test_volley_spends_powder()
	_test_no_powder_player_cannot_fire()
	_test_no_powder_enemy_cannot_fire()
	_test_recruit_data()
	_test_reinforce_adds_and_widens_layout()
	_test_recruit_charges_per_soldier_added()
	_test_recruit_partial_reinforcement()
	_test_recruit_cap_enforced()
	_test_recruit_requires_owned_village()
	_test_recruit_requires_radius()
	_test_recruit_requires_not_routed()
	_test_player_recruit_order()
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
	# Task 007 data: panic, combat, fire-hit morale, backward speed, regen.
	_check(is_equal_approx(s.panic_speed_mps, 10.0), "panic flees at 10 m/s (data/)")
	_check(is_equal_approx(s.panic_s, 20.0), "panic lasts at most 20 s (data/)")
	_check(is_equal_approx(s.panic_recover_morale, 40.0), "panic ends with morale 40 (data/)")
	_check(is_equal_approx(s.combat_end_s, 60.0), "combat ends 60 s after the last engagement (data/)")
	_check(is_equal_approx(s.fire_hit_morale, 0.5), "a hit landed wins 0.5 morale (data/)")
	_check(is_equal_approx(s.backward_speed_mps, 1.0), "backward steps are 1.0 m/s (data/)")
	_check(is_equal_approx(s.morale_regen_per_s, 0.25), "passive regen is 0.25/s (data/)")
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
	_check(is_equal_approx(r.panic_left_s, s.panic_s), "rout starts the 20 s panic timer")
	_check(r.in_combat(), "being fired at opens the combat window")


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
	for i in 4000:  # 200 s: enough to climb from 52.5 to the max at 0.25/s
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


## Task 007: rout triggers panic — the regiment flees away from the enemy at
## panic_speed_mps, no control, no firing, no regen. Panic ends when it is out
## of the enemy's shooting range or panic_s has elapsed, whichever comes
## first: then it halts, control returns and morale is panic_recover_morale.
func _test_panic() -> void:
	var s := _stats()
	var b := Battle.make(160.0)
	b.player.apply_hits(60)
	_check(b.player.routed, "sustained fire routes the regiment into panic")
	_check(not b.over, "a rout alone does not end the battle")
	# Panic blocks control and firing.
	var start_pos := b.player.pos
	b.order_player_move(Vector2(-700.0, 0.0))
	_check(not b.player.marching, "a panicked regiment ignores march orders")
	b.player_key_move(1.0, 0.0)
	_check(b.player.key_move == Vector2.ZERO, "a panicked regiment ignores key movement")
	_check(not b.player.can_fire(b.distance_m), "a panicked regiment cannot fire")
	b.player_volley()
	_check(b.pending_events.is_empty(), "a panicked regiment's volley does nothing")
	# It flees away from the enemy at the data/ panic speed.
	b.step(Battle.TICK)
	var fled := start_pos.distance_to(b.player.pos)
	_check(is_equal_approx(fled, s.panic_speed_mps * Battle.TICK), \
			"panic flees at 10 m/s (%.3f m in one tick)" % fled)
	_check(b.player.pos.x < start_pos.x, "the regiment flees away from the enemy")
	# Out of the enemy's shooting range the panic ends: halt, morale 40,
	# control returns. (40 m to cover at 10 m/s ≈ 4 s, well inside panic_s.)
	var t := Battle.TICK
	while b.player.routed and t < 30.0:
		b.step(Battle.TICK)
		t += Battle.TICK
	var reach_s := (s.max_range_m - 160.0) / s.panic_speed_mps
	_check(not b.player.routed, "out of the enemy's range the panic ends")
	_check(t >= reach_s - 2.0 * Battle.TICK and t <= reach_s + 2.0 * Battle.TICK, \
			"panic ran until out of range (%.2f s)" % t)
	var halted_pos := b.player.pos
	b.step(Battle.TICK)
	_check(b.player.pos == halted_pos, "after panic the regiment halts")
	_check(is_equal_approx(b.player.morale, s.panic_recover_morale), "panic ends with morale 40")
	b.order_player_move(Vector2(-700.0, 0.0))
	_check(b.player.marching, "after panic the regiment takes orders again")
	b.player.stop()
	# The 20 s timer ends panic even while the enemy stays inside shooting
	# range: keep red 160 m off, mid-reload, so only the timer can end it.
	var b2 := Battle.make(160.0)
	b2.player.apply_hits(60)
	t = 0.0
	while b2.player.routed and t < 30.0:
		b2.enemy.pos = b2.player.pos + Vector2(160.0, 0.0)
		b2.enemy.reload_left = 999.0
		b2.step(Battle.TICK)
		t += Battle.TICK
	_check(not b2.player.routed, "the enemy in range does not hold panic open past 20 s")
	_check(t >= s.panic_s - 2.0 * Battle.TICK and t <= s.panic_s + 2.0 * Battle.TICK, \
			"panic ends after at most 20 s (%.2f s)" % t)
	_check(is_equal_approx(b2.player.morale, s.panic_recover_morale), "the timeout returns morale 40")
	_check(not b2.over, "one routed regiment still does not end the battle")
	# No regen while panicked.
	var r := Regiment.create(s, Vector2.RIGHT)
	r.routed = true
	r.morale = 20.0
	r.tick(5.0)
	_check(is_equal_approx(r.morale, 20.0), "no regen while panicked")


## Task 007: combat starts when a regiment fires or is fired at and ends 60 s
## after the last such event; passive morale regen runs only outside combat.
func _test_combat_state() -> void:
	var s := _stats()
	var r := Regiment.create(s, Vector2.RIGHT)
	r.pos = Vector2(-100.0, 0.0)
	var e := Regiment.create(s, Vector2.LEFT)
	e.pos = Vector2.ZERO
	_check(not r.in_combat(), "a fresh regiment is not in combat")
	r.fire_volley(e, 100.0, RandomNumberGenerator.new())
	_check(r.in_combat(), "firing starts combat")
	r.morale = 50.0
	for i in 200:  # 10 s of ticks inside the combat window
		r.tick(Battle.TICK)
	_check(is_equal_approx(r.morale, 50.0), "no passive regen in combat")
	# The window is 60 s after the LAST event: a fresh hit reopens it.
	for i in 1000:  # 50 s: 60 s total have passed, combat is over
		r.tick(Battle.TICK)
	r.apply_hits(1)
	_check(r.in_combat(), "being fired at reopens the combat window")
	for i in 1199:  # 59.95 s after the last event
		r.tick(Battle.TICK)
	_check(r.in_combat(), "still in combat just short of 60 s")
	r.tick(Battle.TICK)
	_check(not r.in_combat(), "combat ends 60 s after the last event")
	# Passive regen resumes outside combat at the data/ rate.
	r.morale = 50.0
	for i in 200:  # 10 s
		r.tick(Battle.TICK)
	_check(is_equal_approx(r.morale, 50.0 + s.morale_regen_per_s * 10.0), \
			"outside combat regen is the data/ rate (0.25/s)")


## Task 007: landing hits while firing wins morale back — fire_hit_morale per
## hit, capped at the current maximum.
func _test_fire_hit_morale() -> void:
	var s := _stats()
	var a := Regiment.create(s, Vector2.RIGHT)
	a.pos = Vector2(-100.0, 0.0)
	var t := Regiment.create(s, Vector2.LEFT)
	t.pos = Vector2.ZERO
	a.morale = 50.0
	var hits := a.fire_volley(t, 100.0, RandomNumberGenerator.new())
	_check(hits > 0, "the volley lands")
	_check(is_equal_approx(a.morale, 50.0 + float(hits) * s.fire_hit_morale), \
			"each hit landed wins 0.5 morale")
	# Capped at the current maximum.
	a.reload_left = 0.0
	a.morale = a.morale_max() - 0.2
	a.fire_volley(t, 100.0, RandomNumberGenerator.new())
	_check(is_equal_approx(a.morale, a.morale_max()), \
			"fire-hit morale caps exactly at the maximum")


## Task 005 end condition: destruction ends the battle; a mutual break (both
## routed at once) ends it as a draw. Task 007 keeps the end conditions.
func _test_end_conditions() -> void:
	var b := Battle.make()
	b.enemy.soldiers = 0
	b.step(Battle.TICK)
	_check(b.over, "destroying a regiment ends the battle")
	_check(b.winner == Battle.Allegiance.PLAYER, "the side that destroyed the enemy wins")
	var b2 := Battle.make()
	b2.player.apply_hits(60)
	b2.enemy.apply_hits(60)
	_check(b2.player.routed and b2.enemy.routed, "both regiments rout into panic")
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


## Task 007 changes the hold-fire outcome: sustained fire still breaks blue,
## but a rout now lets the regiment flee out of range and recover at 40
## instead of standing broken under fire. Red does not pursue (enemy AI is
## out of scope), so the battle stalemates rather than ending in a red win.
func _test_hold_fire_loses() -> void:
	var s := _stats()
	var b := Battle.make()
	var t := 0.0
	var routed := false
	while not b.over and t < 200.0:
		b.step(Battle.TICK)
		t += Battle.TICK
		if not routed and b.player.routed:
			routed = true
			_check(t < 120.0, "sustained fire routes blue within 2 min (%.1f s)" % t)
	_check(routed, "holding fire breaks the regiment")
	_check(not b.over, "the battle stalemates: red cannot pursue the broken regiment")
	_check(not b.player.routed and b.player.morale >= s.panic_recover_morale, \
			"blue broke contact and recovered instead of being destroyed")


## Firing back still wins the firefight — red breaks first — but under task 007
## a routed red flees out of range and recovers at 40, and red AI never
## presses the advantage, so the battle stalemates instead of concluding.
func _test_fire_back_wins() -> void:
	var b := Battle.make()
	var t := 0.0
	var red_routed := false
	while not b.over and t < 400.0:
		if b.player.can_fire(b.distance_m):
			b.player_volley()
		b.step(Battle.TICK)
		t += Battle.TICK
		if not red_routed and b.enemy.routed:
			red_routed = true
			_check(t < 200.0, "red breaks within 200 s (%.1f s)" % t)
	_check(red_routed, "firing back wins the firefight: red routes")
	_check(not b.player.is_destroyed(), "blue survives firing back")
	_check(not b.over, "the battle stalemates: red escapes contact instead of being destroyed")


func _test_key_step_and_sidestep() -> void:
	var s := _stats()
	var step := s.march_speed_mps * Battle.TICK
	var back := s.backward_speed_mps * Battle.TICK
	_check(s.backward_speed_mps < s.march_speed_mps, "backward is slower than forward (data/)")
	var r := Regiment.create(s, Vector2.RIGHT)
	r.set_key_move(1.0, 0.0)  # W: step forward along facing
	r.tick(Battle.TICK)
	_check(r.pos.distance_to(Vector2(step, 0.0)) < 0.001, "W steps forward along facing")
	r.set_key_move(0.0, 1.0)  # D: sidestep right = perpendicular to facing
	r.tick(Battle.TICK)
	_check(r.pos.distance_to(Vector2(step, step)) < 0.001, "D sidesteps right of facing")
	r.set_key_move(0.0, -1.0)  # A: sidestep left
	r.tick(Battle.TICK)
	_check(r.pos.distance_to(Vector2(step, 0.0)) < 0.001, "A sidesteps back left")
	# S: backward steps move at the slower data/ backward speed (task 007)
	var rb := Regiment.create(s, Vector2.RIGHT)
	rb.set_key_move(-1.0, 0.0)
	rb.tick(Battle.TICK)
	_check(rb.pos.distance_to(Vector2(-back, 0.0)) < 0.001, \
			"S steps back at the backward speed (%.1f m/s)" % s.backward_speed_mps)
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


## Task 008: slot layouts — line wide/shallow, column narrow/deep, square a
## hollow block; idle soldiers stand exactly on their formation's slots.
func _test_formation_slots() -> void:
	var s := _stats()
	_check(is_equal_approx(s.re_form_speed_mps, 6.0), "soldiers re-form at 6 m/s (data/)")
	_check(s.line_files > s.column_files, "line spreads wider than column (data/)")
	var r := Regiment.create(s, Vector2.RIGHT)
	var line := r.formation_slots(Regiment.Formation.LINE)
	_check(line.size() == 120, "every soldier has a line slot")
	_check(r.soldier_offsets == line, "a fresh regiment stands in its line slots")
	var line_wide := _slot_span(line, true)
	var line_deep := _slot_span(line, false)
	_check(line_wide > line_deep * 4.0, \
			"line is wide and shallow (%.0f x %.0f m)" % [line_wide, line_deep])
	var column := r.formation_slots(Regiment.Formation.COLUMN)
	_check(_slot_span(column, true) < line_wide and _slot_span(column, false) > line_deep, \
			"column is narrow and deep")
	var square := r.formation_slots(Regiment.Formation.SQUARE)
	_check(square.size() == 120, "every soldier has a square slot")
	_check(_slot_span(square, true) > line_deep and _slot_span(square, false) > line_deep, \
			"square is a block around the centre")
	# Hollow: every slot lies on the bounding-box edge — the middle is empty.
	var half_wide := _slot_span(square, true) / 2.0
	var half_deep := _slot_span(square, false) / 2.0
	var hollow := true
	for off in square:
		var on_edge := is_equal_approx(absf(off.y), half_wide) \
				or is_equal_approx(absf(off.x), half_deep)
		if not on_edge:
			hollow = false
	_check(hollow, "the square is hollow — no slots in the middle")
	# The ring is roughly a world square, not a long rectangle.
	_check(absf(_slot_span(square, true) - _slot_span(square, false)) \
			< 0.1 * _slot_span(square, true), "the square is as wide as it is deep")
	# Compact block, not a spread ring: the square is at most half the line's
	# frontage across, packed at the data/ square spacing.
	_check(_slot_span(square, true) <= line_wide / 2.0, \
			"the square is a compact block (%.0f m across a %.0f m line)" % \
			[_slot_span(square, true), line_wide])
	_check(is_equal_approx(s.square_slot_spacing_m, 2.0), "square walls pack at 2 m (data/)")


## Task 008 follow-up: layouts adapt to the surviving soldier count. Casualties
## re-form the survivors into the adapted layout, and formation orders work on
## a depleted regiment (the old full-strength slots made changes fail).
func _test_casualty_adaptation() -> void:
	var s := _stats()
	var r := Regiment.create(s, Vector2.RIGHT)
	r.apply_hits(40, 1.0)
	_check(r.soldiers == 80, "casualties remove soldiers")
	_check(r.soldier_offsets.size() == 80, "slots resize to the surviving count")
	_check(not r.re_form_targets.is_empty(), "survivors re-form into the adapted layout")
	var line80 := r.formation_slots(Regiment.Formation.LINE)
	_check(line80.size() == 80, "the adapted line layout has one slot per survivor")
	var t := 0.0
	while not r.re_form_targets.is_empty() and t < 60.0:
		r.tick(Battle.TICK)
		t += Battle.TICK
	_check(_same_slot_multiset(r.soldier_offsets, line80), \
			"idle survivors stand on the adapted line layout")
	r.change_formation(Regiment.Formation.SQUARE)
	_check(r.re_form_targets.size() == 80, "a depleted regiment can change formation")
	t = 0.0
	while not r.re_form_targets.is_empty() and t < 60.0:
		r.tick(Battle.TICK)
		t += Battle.TICK
	_check(_same_slot_multiset(r.soldier_offsets, r.formation_slots(Regiment.Formation.SQUARE)), \
			"the depleted square re-form ends on its layout")


## Task 008: soldiers run from their current positions into the new slots —
## no teleporting, arrivals are progressive, and once the re-form is done the
## regiment matches the formation layout exactly.
func _test_re_form_no_teleport() -> void:
	var s := _stats()
	var r := Regiment.create(s, Vector2.RIGHT)
	var start := r.soldier_offsets.duplicate()
	var step := s.re_form_speed_mps * Battle.TICK
	r.change_formation(Regiment.Formation.COLUMN)
	_check(not r.re_form_targets.is_empty(), "a formation change starts a re-form")
	_check(r.formation == Regiment.Formation.LINE, "the re-form runs while the old shape is active")
	r.tick(Battle.TICK)
	var running := 0
	for i in r.soldiers:
		var moved := r.soldier_offsets[i] - start[i]
		_check(moved.length() <= step + 0.0001, \
				"soldier %d moves at most one tick of re-form speed" % i)
		var to_target := r.re_form_targets[i] - start[i]
		if to_target.length() > step:
			_check(is_equal_approx(moved.dot(to_target.normalized()), step), \
					"soldier %d runs straight toward its slot" % i)
			running += 1
	_check(running > 80, "most soldiers are still running after one tick (%d)" % running)
	# No snapping: past the 4 s window the stragglers are still running, and
	# nobody has moved further than speed x time.
	for i in 78:
		r.tick(Battle.TICK)
	_check(r.is_changing_formation(), "the 4 s change window is still open at 3.95 s")
	for i in r.soldiers:
		var moved := r.soldier_offsets[i] - start[i]
		_check(moved.length() <= step * 79 + 0.01, \
       		"soldier %d never teleports (displacement <= speed x time)" % i)
	# The re-form runs until every soldier is in its slot.
	var t := 0.0
	while not r.re_form_targets.is_empty() and t < 60.0:
		r.tick(Battle.TICK)
		t += Battle.TICK
	_check(r.re_form_targets.is_empty(), "the re-form completes (%.1f s)" % t)
	var column_slots := r.formation_slots(Regiment.Formation.COLUMN)
	# The greedy nearest-slot assignment permutes which soldier ends on which
	# slot, so the final positions must cover the layout as a multiset.
	_check(_same_slot_multiset(r.soldier_offsets, column_slots), \
			"after the re-form every soldier stands on a column slot")
	# Ordering a change mid-re-form retargets from the soldiers' current
	# positions — no snap back to the old formation's slots.
	for i in 20:
		r.tick(Battle.TICK)
	var mid := r.soldier_offsets.duplicate()
	r.change_formation(Regiment.Formation.SQUARE)
	_check(not r.re_form_targets.is_empty(), "a new order during re-form starts a new one")
	r.tick(Battle.TICK)
	var retargeted := true
	for i in r.soldiers:
		var moved := r.soldier_offsets[i] - mid[i]
		if moved.length() > step + 0.0001:
			retargeted = false
	_check(retargeted, "the retargeted re-form moves at most one tick per soldier")
	t = 0.0
	while not r.re_form_targets.is_empty() and t < 60.0:
		r.tick(Battle.TICK)
		t += Battle.TICK
	var square_slots := r.formation_slots(Regiment.Formation.SQUARE)
	_check(_same_slot_multiset(r.soldier_offsets, square_slots), \
			"the square re-form also ends on the layout")
	# A routed regiment cannot start a re-form.
	var r2 := Regiment.create(s, Vector2.RIGHT)
	r2.routed = true
	r2.change_formation(Regiment.Formation.COLUMN)
	_check(r2.re_form_targets.is_empty(), "a routed regiment does not re-form")


## Along/across span of a slot layout, in metres.
func _slot_span(slots: PackedVector2Array, across: bool) -> float:
	var lo := INF
	var hi := -INF
	for off in slots:
		var v := off.y if across else off.x
		lo = minf(lo, v)
		hi = maxf(hi, v)
	return hi - lo


## True when two slot lists hold the same positions as a multiset (each slot
## is occupied by exactly one soldier, up to floating-point slack). The
## re-form's greedy nearest-slot assignment permutes soldier -> slot.
func _same_slot_multiset(positions: PackedVector2Array, slots: PackedVector2Array) -> bool:
	if positions.size() != slots.size():
		return false
	var taken := PackedInt32Array()
	taken.resize(slots.size())
	taken.fill(0)
	for pos in positions:
		var found := false
		for j in slots.size():
			if taken[j] == 0 and pos.distance_to(slots[j]) <= 0.001:
				taken[j] = 1
				found = true
				break
		if not found:
			return false
	return true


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


## Task 009 data: the militia garrison and the capture values live in data/.
func _test_village_data() -> void:
	var s := _stats()
	var m := _militia_stats()
	var rules := _capture_rules()
	_check(m.starting_soldiers == 30, "the militia garrison is about 30 men (data/)")
	_check(m.starting_soldiers < s.starting_soldiers, "militia has fewer soldiers than line")
	_check(m.morale_base < s.morale_base, "militia morale is weaker than line's")
	_check(m.starting_command_figures == 0, "militia has no command figures")
	_check(m.max_range_m < s.max_range_m, "militia range is shorter than line's")
	_check(is_equal_approx(rules.capture_radius_m, 20.0), "capture radius is ~20 m (data/)")
	_check(is_equal_approx(rules.capture_hold_s, 10.0), "capture hold is 10 s (data/)")


func _militia_stats() -> UnitStats:
	return preload("res://game/data/militia.tres") as UnitStats


func _capture_rules() -> CaptureRules:
	return preload("res://game/data/capture_rules.tres") as CaptureRules


## A battle with the armies 800 m apart (neither shoots the other) and one
## village at the given position. The caller places the regiments.
func _village_battle(village_pos := Vector2.ZERO) -> Battle:
	var b := Battle.make(800.0)
	b.add_village(Village.make(village_pos, _militia_stats(), \
			_capture_rules().capture_radius_m, _capture_rules().capture_hold_s))
	return b


## Task 009: a village starts neutral with a live militia garrison; Battle
## keeps a village list and steps every village.
func _test_village_setup() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	_check(v.owner == Village.Owner.NEUTRAL, "villages start neutral")
	_check(v.militia.soldiers == 30, "the garrison is a 30-man militia regiment")
	_check(not v.militia_cleared(), "a live militia is not cleared")
	_check(v.holding_side == Village.NO_SIDE and v.hold_left_s == 0.0, \
			"no capture is running at the start")


## Task 009: holding the centre captures nothing while the militia lives.
func _test_capture_needs_cleared_militia() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	b.player.pos = v.pos  # stand on the centre with the militia still alive
	for i in 300:  # 15 s: more than the 10 s hold
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.NEUTRAL, \
			"holding the centre does not capture while the militia lives")
	_check(v.holding_side == Village.NO_SIDE, \
			"no capture hold starts against a live garrison")


## Task 009: a routed militia is cleared; one side holding the centre for the
## data/ 10 s changes the owner.
func _test_capture_hold_then_owner_change() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.militia.apply_hits(25)  # routs the garrison without destroying it
	_check(v.militia.routed and not v.militia.is_destroyed(), \
			"the garrison is routed — cleared")
	b.player.pos = v.pos
	for i in 199:
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.NEUTRAL, "not captured before 10 s of holding")
	b.step(Battle.TICK)  # tick 200: the full 10 s have counted
	_check(v.owner == Village.Owner.PLAYER, "the side holding 10 s captures the village")
	_check(v.holding_side == Village.NO_SIDE and v.hold_left_s == 0.0, \
			"the hold resets after the capture")


## Task 009: the timer pauses while the holder leaves the radius and resumes
## when it returns; the holding side is kept while paused.
func _test_capture_timer_pauses_and_resumes() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.militia.apply_hits(25)
	b.player.pos = v.pos
	for i in 100:  # 5 s of holding
		b.step(Battle.TICK)
	_check(v.holding_side == Village.Owner.PLAYER and v.owner == Village.Owner.NEUTRAL, \
			"the player is holding the cleared village")
	_check(is_equal_approx(v.hold_left_s, 5.0), "5 s of the 10 s hold have counted")
	b.player.pos = v.pos + Vector2(60.0, 0.0)  # holder leaves the radius
	for i in 20:
		b.step(Battle.TICK)
	_check(is_equal_approx(v.hold_left_s, 5.0), \
			"the timer pauses while the holder is outside the radius")
	_check(v.holding_side == Village.Owner.PLAYER, "the hold is kept while paused")
	b.player.pos = v.pos  # holder returns
	for i in 100:  # another 5 s
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.PLAYER, "the hold resumes and completes")


## Task 009: a different side entering resets the timer to a full hold for
## that side, and can capture.
func _test_capture_other_side_resets() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.militia.apply_hits(25)
	b.player.pos = v.pos
	for i in 100:  # 5 s of player holding
		b.step(Battle.TICK)
	_check(v.holding_side == Village.Owner.PLAYER, "the player holds for 5 s")
	b.player.pos = Vector2(-400.0, 0.0)  # player leaves
	b.enemy.pos = v.pos  # enemy takes the centre
	b.step(Battle.TICK)
	_check(v.holding_side == Village.Owner.ENEMY, "the enemy takes over the hold")
	_check(is_equal_approx(v.hold_left_s, _capture_rules().capture_hold_s - Battle.TICK), \
			"a different side resets the timer to a full hold")
	for i in 199:
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.ENEMY, "the enemy captures after its own 10 s")


## Task 009: a militia that recovers from rout is no longer cleared and
## resets the timer; re-clearing it (here: destroying it) lets the hold run.
func _test_capture_militia_recovery_resets() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.militia.apply_hits(25)
	b.player.pos = v.pos
	for i in 100:  # 5 s of holding
		b.step(Battle.TICK)
	_check(v.holding_side == Village.Owner.PLAYER, "the player is holding")
	# The garrison recovers (task 007 panic ends): the timer resets.
	v.militia.routed = false
	v.militia.morale = v.militia.stats.panic_recover_morale
	v.militia.pos = v.pos
	for i in 30:
		b.step(Battle.TICK)
	_check(not v.militia_cleared(), "a recovered militia is not cleared")
	_check(v.owner == Village.Owner.NEUTRAL, "a recovered militia blocks the capture")
	_check(v.holding_side == Village.NO_SIDE and v.hold_left_s == 0.0, \
			"a recovered militia resets the capture timer")
	# Rout it again — hard enough to destroy — and the hold completes.
	v.militia.apply_hits(25)
	_check(v.militia_cleared(), "a destroyed militia is cleared")
	b.player.pos = v.pos
	for i in 200:
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.PLAYER, \
			"after re-clearing the garrison the hold completes")


## Task 009: both sides inside the radius is contested — nobody holds, so
## nobody captures.
func _test_capture_contested_both_sides() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.militia.apply_hits(25)
	b.enemy.reload_left = 999.0  # keep red from shooting the player mid-test
	b.player.pos = v.pos + Vector2(10.0, 0.0)
	b.enemy.pos = v.pos + Vector2(-10.0, 0.0)
	for i in 400:  # 20 s: twice the hold
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.NEUTRAL, \
			"both sides inside the radius is contested — nobody captures")
	_check(v.holding_side == Village.NO_SIDE, "no side holds while contested")


## Task 009: a captured village can be recaptured by the other side, and
## holding a village you already own does nothing.
func _test_capture_recapture_and_own_hold() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.militia.apply_hits(100)  # destroy the garrison: cleared for good
	b.player.pos = v.pos
	for i in 200:
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.PLAYER, "the player captures first")
	# Holding your own village changes nothing.
	for i in 300:
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.PLAYER, "holding your own village captures nothing")
	# The enemy takes it back.
	b.player.pos = Vector2(-400.0, 0.0)
	b.enemy.pos = v.pos
	for i in 200:
		b.step(Battle.TICK)
	_check(v.owner == Village.Owner.ENEMY, "the enemy can recapture a player village")


## Task 009: the militia fires automatically at the nearer regiment in its
## range, like red does against the player.
func _test_militia_fires_at_nearest_regiment() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	b.player.pos = v.pos + Vector2(100.0, 0.0)  # inside the militia's 150 m range
	for i in 10:
		b.step(Battle.TICK)
	_check(b.player.soldiers < 120, "the militia fires at a regiment in range")
	# Beyond the militia's range it holds fire.
	var b2 := _village_battle()
	b2.player.pos = b2.villages[0].pos + Vector2(-250.0, 0.0)
	for i in 10:
		b2.step(Battle.TICK)
	_check(b2.player.soldiers == 120, "the militia holds fire beyond its range")


## Task 009: a routed militia panics like any regiment — it flees away from
## the nearest army and recovers with the data/ morale (task 007 rules).
func _test_militia_panic_flees_and_recovers() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	b.player.pos = v.pos + Vector2(50.0, 0.0)
	v.militia.apply_hits(25)
	_check(v.militia.routed, "the garrison routes")
	var t := 0.0
	while v.militia.routed and t < 30.0:
		b.step(Battle.TICK)
		t += Battle.TICK
	_check(not v.militia.routed, "the routed garrison recovers")
	_check(t <= v.militia.stats.panic_s + Battle.TICK, \
			"the panic ends within the data/ panic_s (%.1f s)" % t)
	_check(is_equal_approx(v.militia.morale, v.militia.stats.panic_recover_morale), \
			"the garrison recovers at the data/ morale")
	_check(v.militia.pos.x < v.pos.x, "the garrison flees away from the player")


## Task 010 data: rates, starting stockpiles and the volley powder cost live
## in data/ (game/data/economy.tres). The volley cost follows the C2
## reference (fusilier: 5 coal per shot).
func _test_economy_data() -> void:
	var e := _economy()
	_check(is_equal_approx(e.powder_per_volley, 5.0), \
			"a volley costs 5 powder (C2 reference: 5 coal per shot)")
	_check(e.powder_per_village_per_s > 0.0 and e.supplies_per_village_per_s > 0.0, \
			"village production rates are positive (data/)")
	_check(e.starting_powder >= 0.0 and e.starting_supplies >= 0.0, \
			"starting stockpiles are non-negative (data/)")


func _economy() -> EconomyRules:
	return preload("res://game/data/economy.tres") as EconomyRules


## Task 010: a battle starts with the data/ stockpiles for both sides.
func _test_starting_stockpiles() -> void:
	var b := Battle.make()
	var e := _economy()
	_check(is_equal_approx(b.powder_player, e.starting_powder), \
			"the player starts with the data/ powder")
	_check(is_equal_approx(b.powder_enemy, e.starting_powder), \
			"the enemy starts with the data/ powder")
	_check(is_equal_approx(b.supplies_player, e.starting_supplies), \
			"the player starts with the data/ supplies")
	_check(is_equal_approx(b.supplies_enemy, e.starting_supplies), \
			"the enemy starts with the data/ supplies")


## Task 010: each village owned by a side produces powder and supplies for
## that side per second at the data/ rates; a neutral village produces
## nothing. Armies 800 m apart: no volleys interfere.
func _test_village_production() -> void:
	var b := _village_battle()
	var e := _economy()
	var v := b.villages[0]
	# Neutral: nothing accumulates.
	for i in 20:
		b.step(Battle.TICK)
	_check(is_equal_approx(b.powder_player, e.starting_powder), \
			"a neutral village produces no powder")
	_check(is_equal_approx(b.supplies_player, e.starting_supplies), \
			"a neutral village produces no supplies")
	# Player-owned: 1 s of production at the data/ rates.
	v.owner = Village.Owner.PLAYER
	for i in 20:
		b.step(Battle.TICK)
	_check(absf(b.powder_player - (e.starting_powder + e.powder_per_village_per_s)) < 0.0001, \
			"a player village produces the data/ powder per second")
	_check(absf(b.supplies_player - (e.starting_supplies + e.supplies_per_village_per_s)) < 0.0001, \
			"a player village produces the data/ supplies per second")
	# The enemy's stockpiles are untouched by a player village.
	_check(is_equal_approx(b.powder_enemy, e.starting_powder), \
			"a player village does not feed the enemy")


## Task 010: an enemy-owned village produces for the enemy only.
func _test_enemy_village_production() -> void:
	var b := _village_battle()
	var e := _economy()
	b.villages[0].owner = Village.Owner.ENEMY
	for i in 20:
		b.step(Battle.TICK)
	_check(absf(b.powder_enemy - (e.starting_powder + e.powder_per_village_per_s)) < 0.0001, \
			"an enemy village produces the data/ powder per second for red")
	_check(absf(b.supplies_enemy - (e.starting_supplies + e.supplies_per_village_per_s)) < 0.0001, \
			"an enemy village produces the data/ supplies per second for red")
	_check(is_equal_approx(b.powder_player, e.starting_powder), \
			"an enemy village does not feed the player")


## Task 010: every volley that fires spends powder_per_volley from the
## shooter's stockpile — player volleys and red's automatic volleys alike.
## Firing never spends supplies in this task (they only accumulate).
func _test_volley_spends_powder() -> void:
	var b := Battle.make()
	var e := _economy()
	var supplies_before := b.supplies_player
	b.player_volley()
	_check(b.pending_events.size() == 1, "the volley fired (in range, ready)")
	_check(absf(b.powder_player - (e.starting_powder - e.powder_per_volley)) < 0.0001, \
			"a player volley spends the data/ powder cost")
	_check(is_equal_approx(b.supplies_player, supplies_before), \
			"firing does not spend supplies (task 011 spends them)")
	# Red's automatic volley spends red's powder the same way.
	b.drain_events()
	b.enemy.reload_left = 0.0
	b.step(Battle.TICK)
	_check(b.pending_events.size() == 1, "red fired its automatic volley")
	_check(absf(b.powder_enemy - (e.starting_powder - e.powder_per_volley)) < 0.0001, \
			"an enemy volley spends the data/ powder cost")


## Task 010: a side with less powder than a volley costs cannot fire — no
## hits, no reload started, no powder spent. Applies to the player.
func _test_no_powder_player_cannot_fire() -> void:
	var b := Battle.make()
	var e := _economy()
	b.powder_player = e.powder_per_volley - 0.1  # just short
	b.player_volley()
	_check(b.pending_events.is_empty(), "without powder the volley does not fire")
	_check(b.enemy.soldiers == 120, "without powder no hits land")
	_check(b.player.reload_left == 0.0, "without powder no reload starts")
	_check(is_equal_approx(b.powder_player, e.powder_per_volley - 0.1), \
			"a blocked volley spends no powder")
	# With exactly the cost it fires and drops to zero.
	b.powder_player = e.powder_per_volley
	b.player_volley()
	_check(b.pending_events.size() == 1, "exactly the cost is enough to fire")
	_check(is_equal_approx(b.powder_player, 0.0), "the last powder is spent")


## Task 010: the powder gate applies to the enemy alike — red with too
## little powder holds fire: no hits on the player, no reload started.
func _test_no_powder_enemy_cannot_fire() -> void:
	var b := Battle.make()
	var e := _economy()
	b.powder_enemy = e.powder_per_volley - 0.1
	b.enemy.reload_left = 0.0  # ready to fire, but broke
	b.step(Battle.TICK)
	_check(b.player.soldiers == 120, "a powderless red lands no hits")
	_check(b.enemy.reload_left == 0.0, "a powderless red does not reload")
	_check(is_equal_approx(b.powder_enemy, e.powder_per_volley - 0.1), \
			"a blocked red volley spends no powder")
	# Once red has the powder it fires again.
	b.powder_enemy = e.powder_per_volley
	b.step(Battle.TICK)
	_check(b.enemy.reload_left > 0.0, "red fires again once it has powder")


## Task 011: the recruit values live in data/ (economy.tres), never in logic.
func _test_recruit_data() -> void:
	var e := _economy()
	_check(is_equal_approx(e.recruit_cost_per_soldier, 25.0), \
			"a recruit costs 25 supplies (C2 reference: 20 food + 5 iron per man)")
	_check(e.recruit_max_soldiers == 120, \
			"the regiment cap is 120 men (data/)")


## Task 011: Regiment.reinforce adds men and widens the layout: every soldier
## has a slot and a re-form target, and the new men start at the regiment
## centre — they run out to their slots, never teleport (task 008 rule).
func _test_reinforce_adds_and_widens_layout() -> void:
	var r := Regiment.create(_stats(), Vector2.RIGHT)
	r.apply_hits(40)  # 80 men
	_check(r.soldiers == 80, "casualties left 80 men")
	r.reinforce(20)
	_check(r.soldiers == 100, "reinforce adds the men")
	_check(r.soldier_offsets.size() == 100, "the layout widens to the new count")
	_check(r.re_form_targets.size() == 100, "every man gets a re-form target")
	var slots := r.formation_slots(r.formation)
	for i in 100:
		_check(slots.has(r.re_form_targets[i]), \
				"re-form targets are real formation slots")
	for i in range(80, 100):
		_check(r.soldier_offsets[i] == Vector2.ZERO, \
				"recruits start at the regiment centre (no teleporting)")
	r.reinforce(0)
	_check(r.soldiers == 100, "reinforce(0) changes nothing")


## Task 011: recruiting charges recruit_cost_per_soldier per soldier actually
## added, from the recruiting side's supplies only.
func _test_recruit_charges_per_soldier_added() -> void:
	var b := _village_battle()
	var e := _economy()
	var v := b.villages[0]
	v.owner = Village.Owner.PLAYER
	b.player.pos = v.pos
	b.player.apply_hits(50)  # 70 men; room for 50 more
	var added := b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	# 50 supplies at 25 per man: exactly 2 men.
	_check(added == 2, "the stockpile buys 2 men at 25 supplies each")
	_check(b.player.soldiers == 72, "the 2 recruits joined the regiment")
	_check(is_equal_approx(b.supplies_player, 0.0), \
			"the cost is charged per man actually added")
	_check(is_equal_approx(b.supplies_enemy, e.starting_supplies), \
			"recruiting does not touch the enemy stockpile")


## Task 011: partial reinforcement — spend what the stockpile allows, up to
## the cap; a stockpile below one man's cost recruits nothing and spends
## nothing.
func _test_recruit_partial_reinforcement() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.owner = Village.Owner.PLAYER
	b.player.pos = v.pos
	b.player.apply_hits(50)  # 70 men
	b.supplies_player = 60.0  # 2 full men + 10 left over
	var added := b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 2, "60 supplies buy 2 men (floor of 60/25)")
	_check(b.player.soldiers == 72, "the recruits joined")
	_check(is_equal_approx(b.supplies_player, 10.0), \
			"only the charged cost is spent, the rest stays")
	# 10 supplies left: below the cost of one man — nothing happens.
	added = b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 0, "less than one man's cost recruits nothing")
	_check(is_equal_approx(b.supplies_player, 10.0), "a blocked recruit spends nothing")
	_check(b.player.soldiers == 72, "a blocked recruit adds no men")


## Task 011: the cap — casualties can be replaced but never pushed past
## recruit_max_soldiers; a full regiment recruits nothing.
func _test_recruit_cap_enforced() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.owner = Village.Owner.PLAYER
	b.player.pos = v.pos
	# A full regiment (120/120) has no room at all.
	var added := b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 0, "a full regiment recruits nothing")
	_check(is_equal_approx(b.supplies_player, _economy().starting_supplies), \
			"a blocked recruit spends no supplies")
	# 10 men down: room for exactly 10, even with a huge stockpile.
	b.player.apply_hits(10)
	b.supplies_player = 10000.0
	added = b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 10, "the cap limits the reinforcement to the missing men")
	_check(b.player.soldiers == 120, "the regiment is back to the cap, not past it")
	_check(is_equal_approx(b.supplies_player, 10000.0 - 250.0), \
			"only the men actually added are charged")
	added = b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 0, "at the cap, no more recruits")


## Task 011: recruiting needs a village the regiment's side owns — a neutral
## or enemy-held village refuses. The rule is side-symmetric: the enemy may
## recruit at its own village (red's AI starts using it in a later task).
func _test_recruit_requires_owned_village() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	b.player.pos = v.pos
	b.player.apply_hits(50)
	var added := b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 0, "a neutral village cannot recruit")
	_check(b.player.soldiers == 70, "a blocked recruit adds no men")
	v.owner = Village.Owner.ENEMY
	added = b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 0, "an enemy-held village cannot recruit for the player")
	# The enemy recruits at its own village.
	b.enemy.pos = v.pos
	b.enemy.apply_hits(50)
	b.supplies_enemy = 100.0
	added = b.recruit(Battle.Allegiance.ENEMY, b.enemy, v)
	_check(added == 4, "the enemy recruits at its own village (100 supplies = 4 men)")
	_check(b.enemy.soldiers == 74, "the enemy's recruits joined")
	_check(is_equal_approx(b.supplies_enemy, 0.0), "the enemy is charged per man added")


## Task 011: the regiment must stand within the village's capture radius to
## recruit there — the same radius as capturing (task 009).
func _test_recruit_requires_radius() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.owner = Village.Owner.PLAYER
	b.player.apply_hits(50)
	b.player.pos = v.pos + Vector2(v.capture_radius_m + 5.0, 0.0)
	var added := b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 0, "outside the capture radius, no recruiting")
	_check(b.player_recruit_village() == null, \
			"no recruit target outside the radius")
	b.player.pos = v.pos + Vector2(v.capture_radius_m - 1.0, 0.0)
	_check(b.player_recruit_village() == v, \
			"inside the radius the village is the recruit target")
	added = b.player_recruit()
	_check(added == 2, "inside the radius the player recruits via the order")


## Task 011: a routed regiment cannot recruit — it is breaking away, not
## standing at the village.
func _test_recruit_requires_not_routed() -> void:
	var b := _village_battle()
	var v := b.villages[0]
	v.owner = Village.Owner.PLAYER
	b.player.pos = v.pos
	b.player.apply_hits(100)  # routs the regiment (morale far below rout_morale)
	_check(b.player.routed, "the regiment is routed")
	var added := b.recruit(Battle.Allegiance.PLAYER, b.player, v)
	_check(added == 0, "a routed regiment cannot recruit")
	_check(b.player.soldiers == 20, "a routed recruit adds no men")
	_check(is_equal_approx(b.supplies_player, _economy().starting_supplies), \
			"a routed recruit spends no supplies")


## Task 011: the player order (key V) finds the nearest owned village within
## radius and recruits there; with none nearby it does nothing.
func _test_player_recruit_order() -> void:
	var b := _village_battle()
	var v := b.villages[0]  # at (0, 0)
	b.player.apply_hits(50)
	_check(b.player_recruit() == 0, "with no owned village nearby, V does nothing")
	v.owner = Village.Owner.PLAYER
	# A second owned village 30 m east; the player stands between them,
	# inside both radii — the nearer one is the recruit target.
	var v2 := Village.make(Vector2(30.0, 0.0), _militia_stats(), \
			_capture_rules().capture_radius_m, _capture_rules().capture_hold_s)
	v2.owner = Village.Owner.PLAYER
	b.add_village(v2)
	b.player.pos = Vector2(14.0, 0.0)  # 14 m from v, 16 m from v2
	_check(b.player_recruit_village() == v, \
			"the nearest owned village in radius is the target")
	b.player.pos = v.pos
	var added := b.player_recruit()
	_check(added == 2, "at an owned village V recruits as much as the stockpile allows")
	_check(b.player.soldiers == 72, "the recruits joined via the order")
	_check(is_equal_approx(b.supplies_player, 0.0), \
			"the order charges the data/ cost per man added")
