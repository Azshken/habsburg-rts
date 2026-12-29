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

## World position in meters and the current march order. Movement is sim state
## (task 001); the view only draws it.
var pos: Vector2 = Vector2.ZERO
var move_target: Vector2 = Vector2.ZERO
var marching: bool = false

## Within this many meters of the destination counts as arrived.
const ARRIVE_EPSILON_M := 2.0


static func create(p_stats: UnitStats, p_facing: Vector2) -> Regiment:
	var r := Regiment.new()
	r.stats = p_stats
	r.soldiers = p_stats.starting_soldiers
	r.morale = p_stats.morale_max
	r.facing = p_facing
	return r


## Order: march to target (world meters). A routed regiment cannot be controlled.
func issue_move(target: Vector2) -> void:
	if routed:
		return
	move_target = target
	marching = true


func can_fire(distance_m: float) -> bool:
	return (not routed) and (not marching) and reload_left <= 0.0 \
		and distance_m <= stats.max_range_m and soldiers > 0


## Fires at target per the GAME_MECHANICS.md shooting rules.
## Returns hits landed (0 if it could not fire).
func fire_volley(target: Regiment, distance_m: float, rng: RandomNumberGenerator) -> int:
	if not can_fire(distance_m):
		return 0
	var accuracy := 0.5 * (1.0 - distance_m / stats.max_range_m)
	var hits := int(soldiers * accuracy * rng.randf_range(0.7, 1.3))
	hits = mini(hits, target.soldiers)
	target.apply_hits(hits)
	reload_left = stats.reload_seconds
	return hits


func apply_hits(hits: int) -> void:
	soldiers = maxi(0, soldiers - hits)
	morale -= float(hits) * stats.morale_per_hit
	if morale <= stats.rout_morale:
		routed = true


func is_destroyed() -> bool:
	return soldiers <= 0


func tick(dt: float) -> void:
	reload_left = maxf(0.0, reload_left - dt)
	_tick_movement(dt)


## Turns toward the march target and advances along facing at the march speed
## from data/. Stops at the destination; a routed regiment holds position.
func _tick_movement(dt: float) -> void:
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
		var next := pos + facing * (stats.march_speed_mps * dt)
		if next.distance_to(move_target) < dist:
			pos = next
