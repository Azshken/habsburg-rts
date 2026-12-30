class_name Regiment
extends RefCounted
## One regiment: the unit of logic. Soldiers are an abstract count here;
## the view turns them into visual slots. No nodes, no rendering (sim/ rule).

var stats: UnitStats
var soldiers: int
var morale: float
var facing: Vector2 = Vector2.RIGHT
var reload_left: float = 0.0
var routed: bool = false

## Morale bookkeeping (task 005). command_figures counts the living officer,
## drummer and flag bearer: they start alive (stats.starting_command_figures)
## and each raises the morale maximum. kills is the enemy soldiers this
## regiment has destroyed (+1 max per 5).
var command_figures: int = 0
var kills: int = 0

## Panic (task 007): seconds of panic left (stats.panic_s), counted while the
## regiment is routed. Battle (_tick_panic) flees it away from the enemy; when
## the timer runs out — or the enemy is out of shooting range — panic ends.
var panic_left_s: float = 0.0

## Combat state (task 007): seconds of the combat window left after the last
## engagement (the regiment fired or was fired at). While > 0 the regiment is
## in combat and gets no passive morale regen.
var combat_left_s: float = 0.0

## World position in meters and the current march order. Movement is sim state
## (task 001); the view only draws it.
var pos: Vector2 = Vector2.ZERO
var move_target: Vector2 = Vector2.ZERO
var marching: bool = false

## Keyboard control (task 004), local to the regiment: key_move .y is forward
## (+W) / back (-S), .x is sidestep right (+D) / left (-A). turn_hold is -1
## while Q is held (turn left), +1 while E is held (turn right), else 0.
var key_move := Vector2.ZERO
var turn_hold := 0.0

## Aimed turn step (task 004, Shift+Q/E): while Shift is held, aiming_turn is
## true and aim_turn_facing is the marker the view draws. Releasing Shift
## executes it: turning_to then rotates toward turn_target at the data/ turn
## rate until reached.
var aiming_turn := false
var aim_turn_facing := Vector2.ZERO
var turning_to := false
var turn_target := Vector2.ZERO

## About-face (task 004): seconds of wind-up left before facing reverses 180°.
## While it counts down the regiment holds position; 0 means not winding up.
var about_face_left := 0.0

## Formations (task 006). `formation` is the settled shape; while a change is
## pending the regiment keeps its old shape but gets no formation bonus.
enum Formation { LINE, COLUMN, SQUARE }
const NO_FORMATION := -1
var formation: Formation = Formation.LINE
var pending_formation: int = NO_FORMATION
var formation_change_left: float = 0.0

## Formation slots (task 008). soldier_offsets are regiment-local metres:
## .x runs along facing (depth), .y across it. Idle soldiers stand exactly on
## their formation's slots; the view turns them into world positions, so the
## slots follow the regiment's facing while marching and turning. A formation
## change sets re_form_targets: every soldier runs from its current offset to
## its target at stats.re_form_speed_mps — no teleporting. Re-forming runs
## until the last soldier arrives, even past the 4 s change window; targets
## are empty once the regiment is settled.
var soldier_offsets := PackedVector2Array()
var re_form_targets := PackedVector2Array()

## Stand-ground (task 006): seconds currently idle in a stand-ground formation,
## and whether that idle time has reached the data/ threshold.
var idle_s: float = 0.0
var stand_ground_active: bool = false

## Within this many meters of the destination counts as arrived.
const ARRIVE_EPSILON_M := 2.0
## Fixed-tick timers can accumulate a tiny floating-point shortfall; treating
## sub-microsecond remainders as zero keeps 4 s / 60 s / 5 s exact in tests.
const TIME_EPSILON_S := 0.000001


static func create(p_stats: UnitStats, p_facing: Vector2) -> Regiment:
	var r := Regiment.new()
	r.stats = p_stats
	r.soldiers = p_stats.starting_soldiers
	r.command_figures = p_stats.starting_command_figures
	r.morale = r.morale_max()
	r.facing = p_facing
	r.soldier_offsets = r.formation_slots(Regiment.Formation.LINE)
	return r


## Slot layout for a formation: one offset (x along facing, y across) per
## soldier, regiment-centred, in metres. Line is wide and shallow, column
## narrow and deep, square a hollow block. Casualties simply use fewer slots.
func formation_slots(f: int) -> PackedVector2Array:
	var n := maxi(1, soldiers)
	var out := PackedVector2Array()
	out.resize(n)
	if f == Formation.SQUARE:
		var grid := _square_grid(n)
		var cells := _square_cells(grid.x, grid.y)
		var chosen := _spread_cells(cells, n)
		for i in n:
			var c: Vector2i = chosen[i]
			out[i] = Vector2((float(grid.y - 1) / 2.0 - float(c.y)) * stats.square_slot_spacing_m, \
					(float(c.x) - (float(grid.x) - 1.0) / 2.0) * stats.square_slot_spacing_m)
		return out
	var files := maxi(1, stats.line_files if f == Formation.LINE else stats.column_files)
	var ranks := int(ceil(float(n) / float(files)))
	for i in n:
		var rank := i / files
		var file := i % files
		out[i] = Vector2((float(ranks - 1) / 2.0 - float(rank)) * stats.slot_depth_m, \
				(float(file) - (float(files) - 1.0) / 2.0) * stats.slot_width_m)
	return out


## Grid size of the hollow square that holds n men: a square ring (files ==
## ranks, so the block is as wide as it is deep) just big enough, packed at
## stats.square_slot_spacing_m. A ring that holds more cells than men leaves
## the surplus as evenly spread gaps (_spread_cells), never an open side.
func _square_grid(n: int) -> Vector2i:
	var side := maxi(2, int(ceil(float(n + 4) / 4.0)))
	return Vector2i(side, side)


## Picks n of the P perimeter cells spread as evenly as possible, so a ring
## holding more cells than men shows small gaps around the block instead of
## one open side.
static func _spread_cells(cells: Array[Vector2i], n: int) -> Array[Vector2i]:
	var chosen: Array[Vector2i] = []
	var per := cells.size()
	var placed := 0
	for c in per:
		if int(floor(float(c + 1) * n / per)) > placed:
			chosen.append(cells[c])
			placed += 1
	return chosen


## Perimeter cells of a files x ranks grid, walked front rank, right file,
## back rank, left file — the hollow block's ring, one cell per soldier.
static func _square_cells(files: int, ranks: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for f in files:
		cells.append(Vector2i(f, 0))
	for r in range(1, ranks - 1):
		cells.append(Vector2i(files - 1, r))
	for f in range(files - 1, -1, -1):
		cells.append(Vector2i(f, ranks - 1))
	for r in range(ranks - 2, 0, -1):
		cells.append(Vector2i(0, r))
	return cells


## Order: march to target (world meters). With hold-to-aim this issues when
## the right mouse button is released. Cancels any held keyboard control,
## including a pending aim. A routed regiment cannot be controlled.
func issue_move(target: Vector2) -> void:
	if routed:
		return
	if formation == Formation.SQUARE:
		stop()
		return
	move_target = target
	marching = true
	key_move = Vector2.ZERO
	turn_hold = 0.0
	aiming_turn = false
	turning_to = false
	_reset_stand_ground()


## Order: keyboard movement relative to facing. Non-zero input cancels an
## active march; zero input only clears keyboard movement, never a march.
func set_key_move(fwd: float, side: float) -> void:
	if routed:
		return
	if formation == Formation.SQUARE:
		key_move = Vector2.ZERO
		return
	key_move = Vector2(side, fwd)
	if key_move != Vector2.ZERO:
		marching = false
		_reset_stand_ground()


## Order: hold to rotate (Q left, E right) at the data/ turn rate.
## Non-zero input cancels an active march; zero only clears the hold.
func set_turn_hold(dir: float) -> void:
	if routed:
		return
	turn_hold = clampf(dir, -1.0, 1.0)
	if turn_hold != 0.0:
		marching = false
		_reset_stand_ground()


## Order: aim a small turn step (Shift+Q left / Shift+E right) of
## aim_turn_step_deg from data/. Steps ACCUMULATE: the first press aims one
## step off the current facing, each further press adds a step onto the
## running aim target (Q subtracts / counterclockwise, E adds / clockwise).
## Aiming alone moves nothing; the view shows aim_turn_facing as a marker
## until release executes it.
func aim_turn(left: bool) -> void:
	if routed:
		return
	var angle := deg_to_rad(stats.aim_turn_step_deg)
	if aiming_turn:
		aim_turn_facing = aim_turn_facing.rotated(-angle if left else angle).normalized()
	else:
		aim_turn_facing = facing.rotated(-angle if left else angle).normalized()
		aiming_turn = true
	_reset_stand_ground()


## Order: Shift release — execute the aimed step, if one is pending. The
## regiment then rotates toward the marker at the data/ turn rate.
## Executing a turn cancels an active march.
func execute_aim_turn() -> void:
	if routed or not aiming_turn:
		return
	aiming_turn = false
	turn_target = aim_turn_facing
	turning_to = true
	marching = false
	_reset_stand_ground()


## Order: cancel a pending aim without executing it.
func cancel_aim_turn() -> void:
	aiming_turn = false


## Order (R): about-face. After about_face_delay_s from data/ the facing
## reverses 180° in place. Issuing it halts the regiment: it cancels the
## march, held keyboard control, any pending aim and any executing turn.
func about_face() -> void:
	if routed:
		return
	about_face_left = stats.about_face_delay_s
	marching = false
	key_move = Vector2.ZERO
	turn_hold = 0.0
	aiming_turn = false
	turning_to = false
	_reset_stand_ground()


## Order (1/2/3): change formation. The change takes formation_change_s from
## data/; the old shape stays active until it completes, but no formation bonus
## applies while changing. Soldiers run from their current positions to the
## new formation's slots at the data/ re-form speed (task 008). A routed
## regiment cannot reorganize.
func change_formation(new_formation: int) -> void:
	if routed:
		return
	if new_formation == formation and formation_change_left <= 0.0:
		return
	pending_formation = new_formation
	formation_change_left = stats.formation_change_s
	_begin_re_form(new_formation)
	stop()


## Sets re-form targets for a formation change (task 008): each soldier gets
## the nearest free slot of the new layout, so soldiers run to sensible places
## instead of crossing the whole regiment.
func _begin_re_form(new_formation: int) -> void:
	if soldiers <= 0:
		re_form_targets = PackedVector2Array()
		return
	var slots := formation_slots(new_formation)
	var n := soldiers
	soldier_offsets.resize(n)
	var targets := PackedVector2Array()
	targets.resize(n)
	var taken := PackedInt32Array()
	taken.resize(n)
	taken.fill(0)
	for i in n:
		var best := -1
		var best_d := 1e18
		for j in n:
			if taken[j]:
				continue
			var d := soldier_offsets[i].distance_squared_to(slots[j])
			if d < best_d:
				best_d = d
				best = j
		taken[best] = 1
		targets[i] = slots[best]
	re_form_targets = targets


func is_changing_formation() -> bool:
	return formation_change_left > 0.0


## Current march speed. The column bonus only applies once the formation has
## settled; a regiment caught changing marches at the normal speed.
func current_march_speed_mps() -> float:
	if is_changing_formation() or formation != Formation.COLUMN:
		return stats.march_speed_mps
	return stats.march_speed_mps * stats.column_march_speed_multiplier


## Order (X): halt. Cancels any march order, held keyboard control and any
## pending or in-progress turn, including an about-face wind-up.
func stop() -> void:
	marching = false
	key_move = Vector2.ZERO
	turn_hold = 0.0
	aiming_turn = false
	turning_to = false
	about_face_left = 0.0
	_reset_stand_ground()


func can_fire(distance_m: float) -> bool:
	return (not routed) and (not marching) and key_move == Vector2.ZERO \
		and turn_hold == 0.0 and not turning_to and about_face_left <= 0.0 \
		and reload_left <= 0.0 \
		and distance_m <= stats.max_range_m and soldiers > 0


## Fires at target per the GAME_MECHANICS.md shooting rules.
## Returns hits landed (0 if it could not fire).
func fire_volley(target: Regiment, distance_m: float, rng: RandomNumberGenerator) -> int:
	if not can_fire(distance_m):
		return 0
	var accuracy := 0.5 * (1.0 - distance_m / stats.max_range_m)
	var hits := int(soldiers * accuracy * rng.randf_range(0.7, 1.3))
	hits = mini(hits, target.soldiers)
	# Firing puts the regiment in combat (task 007).
	_start_combat()
	# Task 005: a flank or rear attack drains 1.5x more morale; the hits this
	# regiment lands raise its own morale maximum (+1 per 5 kills).
	var morale_mult := stats.flank_rear_morale_mult if target.is_flank_or_rear(self) else 1.0
	target.apply_hits(hits, morale_mult)
	kills += hits
	# Task 007: landing hits wins morale back, capped at the current maximum.
	morale = minf(morale_max(), morale + float(hits) * stats.fire_hit_morale)
	reload_left = stats.reload_seconds
	return hits


## Casualties and the morale drain from a volley. morale_mult is 1.5 when the
## attack comes from flank or rear (task 005). Being fired at opens the
## combat window (task 007). Routs at or below rout_morale.
func apply_hits(hits: int, morale_mult: float = 1.0) -> void:
	_start_combat()
	soldiers = maxi(0, soldiers - hits)
	_adapt_layout()
	var stand_ground_mult := 1.0 - stats.stand_ground_morale_reduction if stand_ground_active else 1.0
	morale -= float(hits) * stats.morale_per_hit * morale_mult * stand_ground_mult
	if morale <= stats.rout_morale:
		_enter_panic()


## Recruit (task 011): adds `count` men and widens the layout to the new
## count. The cap and the supplies cost are enforced by Battle.recruit —
## the rule owner; this method only adds. New soldiers start at the regiment
## centre (their empty slots) and run out to their formation slots — no
## teleporting (task 008 rule).
func reinforce(count: int) -> void:
	if count <= 0:
		return
	soldiers += count
	_adapt_layout()


## The layout adapts to the regiment's current soldier count (task 008
## follow-up, reused by the task 011 recruits): casualties re-form the
## survivors and recruits widen the ranks, so idle soldiers always stand on
## formation_slots(soldiers) and a formation order can never mismatch the
## slots of a depleted or reinforced regiment. A pending change keeps its
## target formation, now adapted to the current count.
func _adapt_layout() -> void:
	soldier_offsets.resize(soldiers)
	if soldiers <= 0:
		re_form_targets = PackedVector2Array()
		return
	_begin_re_form(pending_formation if is_changing_formation() else formation)


## Rout (task 007): the regiment panics. No control, no firing; Battle flees it
## away from the enemy until it is out of the enemy's shooting range or
## panic_s has elapsed, then control returns with panic_recover_morale.
func _enter_panic() -> void:
	routed = true
	panic_left_s = stats.panic_s
	marching = false
	key_move = Vector2.ZERO
	turn_hold = 0.0
	aiming_turn = false
	turning_to = false
	about_face_left = 0.0
	_reset_stand_ground()


## True while the combat window is open: the regiment fired or was fired at
## within the last stats.combat_end_s seconds (task 007).
func in_combat() -> bool:
	return combat_left_s > TIME_EPSILON_S


func _start_combat() -> void:
	combat_left_s = stats.combat_end_s


## Dynamic morale maximum (task 005, GAME_MECHANICS.md "Morale"): base 65,
## +10 per living command figure, +1 per 5 kills.
func morale_max() -> float:
	var kill_bonus := floori(kills / float(stats.kills_per_morale_bonus))
	return stats.morale_base \
			+ stats.command_figure_morale * float(command_figures) \
			+ stats.kill_morale_bonus * float(kill_bonus)


## True when an attack on this regiment comes from its flank or rear: the
## attacker lies more than flank_rear_angle_deg off the facing, measured from
## this regiment toward the attacker (task 005 geometry).
func is_flank_or_rear(attacker: Regiment) -> bool:
	var to_attacker := attacker.pos - pos
	if to_attacker.length() < 0.001:
		return false
	var front_dot := cos(deg_to_rad(stats.flank_rear_angle_deg))
	return facing.dot(to_attacker.normalized()) < front_dot


func is_destroyed() -> bool:
	return soldiers <= 0


func tick(dt: float) -> void:
	reload_left = maxf(0.0, reload_left - dt)
	if routed:
		panic_left_s = maxf(0.0, panic_left_s - dt)
	# Stand-ground is checked before the formation change finishes so the idle
	# timer starts on the first full tick after the new shape settles.
	_tick_combat(dt)
	_tick_stand_ground(dt)
	_tick_formation(dt)
	_tick_re_form(dt)
	_tick_regen(dt)
	_tick_movement(dt)


## Counts the combat window down (task 007); combat ends combat_end_s after
## the last engagement.
func _tick_combat(dt: float) -> void:
	combat_left_s = maxf(0.0, combat_left_s - dt)


## Finishes a pending formation change. While it runs, `formation` stays on the
## old shape and formation bonuses stay disabled.
func _tick_formation(dt: float) -> void:
	if formation_change_left <= 0.0:
		return
	formation_change_left = maxf(0.0, formation_change_left - dt)
	if formation_change_left <= TIME_EPSILON_S and pending_formation != NO_FORMATION:
		formation_change_left = 0.0
		formation = pending_formation
		pending_formation = NO_FORMATION


## Soldiers run toward their re-form targets at the data/ speed, arriving
## progressively; the re-form ends when the last soldier is in its slot
## (task 008). No snapping: a soldier never moves further than one tick.
func _tick_re_form(dt: float) -> void:
	if re_form_targets.is_empty():
		return
	var step := stats.re_form_speed_mps * dt
	var all_arrived := true
	for i in range(mini(soldiers, mini(soldier_offsets.size(), re_form_targets.size()))):
		var to := re_form_targets[i] - soldier_offsets[i]
		var dist := to.length()
		if dist <= step:
			soldier_offsets[i] = re_form_targets[i]
		else:
			soldier_offsets[i] += to / dist * step
			all_arrived = false
	if all_arrived:
		re_form_targets = PackedVector2Array()


## Stand-ground (task 006): idle time in line or square. Moving, turning or
## issuing an order resets it; column gets no stand-ground bonus.
func _tick_stand_ground(dt: float) -> void:
	if routed or is_changing_formation() or _is_moving_or_turning():
		_reset_stand_ground()
		return
	var threshold := _stand_ground_threshold_s()
	if threshold <= 0.0:
		_reset_stand_ground()
		return
	idle_s += dt
	stand_ground_active = idle_s >= threshold - TIME_EPSILON_S


func _stand_ground_threshold_s() -> float:
	match formation:
		Formation.LINE:
			return stats.stand_ground_line_idle_s
		Formation.SQUARE:
			return stats.stand_ground_square_idle_s
		_:
			return 0.0


func _is_moving_or_turning() -> bool:
	return marching or key_move != Vector2.ZERO or turn_hold != 0.0 \
			or aiming_turn or turning_to or about_face_left > 0.0


func _reset_stand_ground() -> void:
	idle_s = 0.0
	stand_ground_active = false


## Morale regenerates up to the dynamic maximum, never above (task 005) —
## but only outside combat (task 007: passive 0.25/s, combat blocks regen).
## A panicked (routed) regiment does not regen either.
func _tick_regen(dt: float) -> void:
	if routed or in_combat():
		return
	var mx := morale_max()
	if morale < mx:
		morale = minf(morale + stats.morale_regen_per_s * dt, mx)


## Turns while Q/E is held or an aimed step is executing, and steps while a
## WASD key is held; otherwise follows the march order. A routed regiment
## holds position.
func _tick_movement(dt: float) -> void:
	if routed:
		return
	if about_face_left > 0.0:
		# wind-up: the regiment holds position, then reverses facing in place
		about_face_left -= dt
		if about_face_left <= 0.0:
			about_face_left = 0.0
			facing = (-facing).normalized()
		return
	if turn_hold != 0.0:
		var max_turn := deg_to_rad(stats.turn_rate_deg_per_s) * dt
		facing = facing.rotated(signf(turn_hold) * max_turn).normalized()
	elif turning_to:
		var angle := facing.angle_to(turn_target)
		var max_turn := deg_to_rad(stats.turn_rate_deg_per_s) * dt
		if absf(angle) <= max_turn:
			facing = turn_target
			turning_to = false
		else:
			facing = facing.rotated(signf(angle) * max_turn).normalized()
	if key_move != Vector2.ZERO:
		# right of facing in a y-down 2D frame, same convention as the view
		# backward steps (S) move at the slower data/ backward speed (task 007)
		var right := Vector2(-facing.y, facing.x)
		var dir := facing * key_move.y + right * key_move.x
		var speed := stats.backward_speed_mps if key_move.y < 0.0 else current_march_speed_mps()
		pos += dir.normalized() * speed * dt
	else:
		_tick_march(dt)


## Turns toward the march target and advances along facing at the march speed
## from data/. Stops at the destination; a routed regiment holds position.
func _tick_march(dt: float) -> void:
	if not marching or routed:
		return
	var to_target := move_target - pos
	var dist := to_target.length()
	if dist <= ARRIVE_EPSILON_M:
		pos = move_target
		marching = false
		return
	var dir := to_target / dist
	var angle := facing.angle_to(dir)
	var max_turn := deg_to_rad(stats.turn_rate_deg_per_s) * dt
	if absf(angle) <= max_turn:
		facing = dir
	else:
		facing = facing.rotated(signf(angle) * max_turn).normalized()
	if facing.dot(dir) > 0.0:
		var next := pos + facing * (current_march_speed_mps() * dt)
		if next.distance_to(move_target) < dist:
			pos = next
