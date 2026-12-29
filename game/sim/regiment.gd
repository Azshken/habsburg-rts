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


static func create(p_stats: UnitStats, p_facing: Vector2) -> Regiment:
	var r := Regiment.new()
	r.stats = p_stats
	r.soldiers = p_stats.starting_soldiers
	r.morale = p_stats.morale_max
	r.facing = p_facing
	return r


func can_fire(distance_m: float) -> bool:
	return (not routed) and reload_left <= 0.0 \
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
