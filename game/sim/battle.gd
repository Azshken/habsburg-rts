class_name Battle
extends RefCounted
## Steps two regiments on a field they can march across. Rules only: no nodes, no rendering.
## Fixed 20 ticks/s (SKILL.md) and one seeded RNG, so battles are replayable.

const TICK_RATE := 20.0
const TICK := 1.0 / TICK_RATE
const DEFAULT_SEED := 1848
## Red hesitates this long before its first volley: the player's window to seize
## the initiative. Fire early and you win; hold fire and red shoots you up
## (milestone 1: "holding fire changes who wins").
const ENEMY_FIRST_VOLLEY_DELAY := 5.0

## Named Allegiance, not Side: Godot 4.7 has a global enum "Side" and the names collide.
enum Allegiance { PLAYER, ENEMY }

var player: Regiment
var enemy: Regiment
var rng := RandomNumberGenerator.new()
var over: bool = false
var winner: Allegiance = Allegiance.PLAYER

var pending_events: Array[VolleyEvent] = []

var _accumulator := 0.0


## Distance between the regiments in meters, derived from their positions.
var distance_m: float:
	get:
		return player.pos.distance_to(enemy.pos)


static func make(separation_m: float = 160.0, seed_value: int = DEFAULT_SEED) -> Battle:
	var stats := preload("res://game/data/line_infantry.tres") as UnitStats
	var b := Battle.new()
	b.rng.seed = seed_value
	b.player = Regiment.create(stats, Vector2.RIGHT)
	b.enemy = Regiment.create(stats, Vector2.LEFT)
	b.player.pos = Vector2(-separation_m / 2.0, 0.0)
	b.enemy.pos = Vector2(separation_m / 2.0, 0.0)
	b.enemy.reload_left = ENEMY_FIRST_VOLLEY_DELAY
	return b


## Advances the simulation by real-time delta using fixed ticks.
func step(delta: float) -> void:
	if over:
		return
	_accumulator += minf(delta, 0.25)  # clamp so a slow frame cannot spiral
	while _accumulator >= TICK:
		_tick(TICK)
		_accumulator -= TICK


## Player order: fire the blue regiment. Ignored when over, routed or reloading.
func player_volley() -> void:
	if over:
		return
	var hits := player.fire_volley(enemy, distance_m, rng)
	if hits > 0:
		pending_events.append(VolleyEvent.make(Allegiance.PLAYER, hits))
	_check_end()


## Player order: march the blue regiment to target (world meters).
## Ignored when the battle is over or the regiment is routed.
func order_player_move(target: Vector2) -> void:
	if over:
		return
	player.issue_move(target)


## Player orders: keyboard controls (task 004). Ignored when the battle is
## over; the regiment itself ignores them while routed.
func player_key_move(fwd: float, side: float) -> void:
	if over:
		return
	player.set_key_move(fwd, side)


func player_turn_hold(dir: float) -> void:
	if over:
		return
	player.set_turn_hold(dir)


func player_aim_turn(left: bool) -> void:
	if over:
		return
	player.aim_turn(left)


func player_execute_aim() -> void:
	if over:
		return
	player.execute_aim_turn()


func player_about_face() -> void:
	if over:
		return
	player.about_face()


func player_stop() -> void:
	if over:
		return
	player.stop()


## Hands the queued view effects to the view and clears the queue.
func drain_events() -> Array[VolleyEvent]:
	var out := pending_events
	pending_events = []
	return out


func _tick(dt: float) -> void:
	player.tick(dt)
	enemy.tick(dt)
	# Red fires automatically whenever it is ready.
	var hits := enemy.fire_volley(player, distance_m, rng)
	if hits > 0:
		pending_events.append(VolleyEvent.make(Allegiance.ENEMY, hits))
	_check_end()


func _check_end() -> void:
	if player.routed or player.is_destroyed():
		over = true
		winner = Allegiance.ENEMY
	elif enemy.routed or enemy.is_destroyed():
		over = true
		winner = Allegiance.PLAYER
