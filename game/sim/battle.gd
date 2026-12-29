class_name Battle
extends RefCounted
## Steps two regiments fighting at a fixed distance. Rules only: no nodes, no rendering.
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
var distance_m: float = 160.0
var rng := RandomNumberGenerator.new()
var over: bool = false
var winner: Allegiance = Allegiance.PLAYER

var pending_events: Array[VolleyEvent] = []

var _accumulator := 0.0


static func make(distance_m: float = 160.0, seed_value: int = DEFAULT_SEED) -> Battle:
	var stats := preload("res://game/data/line_infantry.tres") as UnitStats
	var b := Battle.new()
	b.distance_m = distance_m
	b.rng.seed = seed_value
	b.player = Regiment.create(stats, Vector2.RIGHT)
	b.enemy = Regiment.create(stats, Vector2.LEFT)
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
