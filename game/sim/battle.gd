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
## NONE means neither side won (task 005: a mutual break is a draw).
enum Allegiance { PLAYER, ENEMY, NONE }

var player: Regiment
var enemy: Regiment
var rng := RandomNumberGenerator.new()
var over: bool = false
var winner: Allegiance = Allegiance.NONE

var pending_events: Array[VolleyEvent] = []

## Villages on the field (task 009). Battle.make() itself keeps none — the
## scenario (main.gd) adds its villages — so the combat rules can be tested
## on their own.
var villages: Array[Village] = []

## Powder and supplies per side (task 010). Villages owned by a side produce
## both per second (data/); every volley that fires spends powder_per_volley
## from the shooter's stockpile — a side with less cannot fire (no hits, no
## reload). Supplies are spent by recruiting (task 011):
## recruit_cost_per_soldier per soldier added at an owned village.
## No stockpile cap yet (follow-up).
var economy: EconomyRules
var powder_player: float = 0.0
var powder_enemy: float = 0.0
var supplies_player: float = 0.0
var supplies_enemy: float = 0.0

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
	b.economy = preload("res://game/data/economy.tres") as EconomyRules
	b.powder_player = b.economy.starting_powder
	b.powder_enemy = b.economy.starting_powder
	b.supplies_player = b.economy.starting_supplies
	b.supplies_enemy = b.economy.starting_supplies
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
## Also gated on powder (task 010): without enough powder the volley does not
## fire at all — no hits, no reload.
func player_volley() -> void:
	if over:
		return
	var hits := _fire_with_powder(player, enemy, true)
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


## Player order (1/2/3): change the blue regiment's formation.
func player_change_formation(formation: int) -> void:
	if over:
		return
	player.change_formation(formation)


## Adds a village to the field (task 009). The scenario sets up three neutral
## villages spread between the two armies.
func add_village(v: Village) -> void:
	villages.append(v)


## Recruit (task 011): reinforce a regiment at a village it owns. Gates: the
## village must be owned by the regiment's side, the regiment must stand
## within the village's capture radius, and it must not be routed or
## destroyed. Cost is charged per soldier actually added
## (economy.recruit_cost_per_soldier supplies). Partial reinforcement is
## allowed: spend what the stockpile allows, up to economy.recruit_max_soldiers
## — casualties can be replaced but never pushed past the cap. Returns the
## number of soldiers added (0 when nothing could be reinforced).
func recruit(side: int, r: Regiment, v: Village) -> int:
	if over or r == null or v == null:
		return 0
	if r.is_destroyed() or r.routed:
		return 0
	var owner: int
	match side:
		Allegiance.PLAYER:
			owner = Village.Owner.PLAYER
		Allegiance.ENEMY:
			owner = Village.Owner.ENEMY
		_:
			return 0
	if v.owner != owner:
		return 0
	if r.pos.distance_to(v.pos) > v.capture_radius_m:
		return 0
	var room := economy.recruit_max_soldiers - r.soldiers
	if room <= 0:
		return 0
	var stock := supplies_player if side == Allegiance.PLAYER else supplies_enemy
	var cost := economy.recruit_cost_per_soldier
	var affordable := int(floor(stock / cost))
	var added := mini(room, affordable)
	if added <= 0:
		return 0
	if side == Allegiance.PLAYER:
		supplies_player -= float(added) * cost
	else:
		supplies_enemy -= float(added) * cost
	r.reinforce(added)
	return added


## The village the player regiment can recruit at right now, or null: the
## nearest village owned by the player that lies within its capture radius.
## Used by player_recruit and the HUD recruit hint (task 011).
func player_recruit_village() -> Village:
	var best: Village = null
	var best_dist := INF
	for v in villages:
		if v.owner != Village.Owner.PLAYER:
			continue
		var d := player.pos.distance_to(v.pos)
		if d <= v.capture_radius_m and d < best_dist:
			best = v
			best_dist = d
	return best


## Player order (key V, task 011): reinforce the blue regiment at an owned
## village it stands near. See recruit() for the rules; returns the soldiers
## added.
func player_recruit() -> int:
	if over:
		return 0
	var v := player_recruit_village()
	if v == null:
		return 0
	return recruit(Allegiance.PLAYER, player, v)


## Fires shooter at target only if it has the powder for it (task 010):
## spends powder_per_volley from the shooter's side stockpile, then fires.
## Without enough powder nothing happens — no hits, no reload started.
## Returns the hits landed (0 when the volley could not or did not fire).
func _fire_with_powder(shooter: Regiment, target: Regiment, is_player: bool) -> int:
	var dist := shooter.pos.distance_to(target.pos)
	if not shooter.can_fire(dist):
		return 0
	if is_player:
		if powder_player < economy.powder_per_volley:
			return 0
		powder_player -= economy.powder_per_volley
	else:
		if powder_enemy < economy.powder_per_volley:
			return 0
		powder_enemy -= economy.powder_per_volley
	return shooter.fire_volley(target, dist, rng)


## Hands the queued view effects to the view and clears the queue.
func drain_events() -> Array[VolleyEvent]:
	var out := pending_events
	pending_events = []
	return out


func _tick(dt: float) -> void:
	player.tick(dt)
	enemy.tick(dt)
	_tick_panic(dt)
	_tick_villages(dt)
	_tick_economy(dt)
	# Red fires automatically whenever it is ready.
	var hits := _fire_with_powder(enemy, player, false)
	if hits > 0:
		pending_events.append(VolleyEvent.make(Allegiance.ENEMY, hits))
	_check_end()


## Villages (task 010): every village owned by a side produces powder and
## supplies for that side at the data/ rates. Neutral villages produce
## nothing. No cap: stockpiles grow without bound (follow-up).
func _tick_economy(dt: float) -> void:
	for v in villages:
		match v.owner:
			Village.Owner.PLAYER:
				powder_player += economy.powder_per_village_per_s * dt
				supplies_player += economy.supplies_per_village_per_s * dt
			Village.Owner.ENEMY:
				powder_enemy += economy.powder_per_village_per_s * dt
				supplies_enemy += economy.supplies_per_village_per_s * dt
			_:
				pass


## Villages (task 009): the militia garrison ticks, panics and fires like any
## regiment, and the capture hold advances. Militia volleys queue no view
## events — the flash lines are drawn between the two armies' regiments.
## Militia volleys do not spend powder yet (follow-up: the garrison fights
## for its village, not for a side's stockpile).
func _tick_villages(dt: float) -> void:
	for v in villages:
		v.militia.tick(dt)
		if v.militia.routed:
			_tick_panic_one(v.militia, _nearest_regiment(v.militia), dt)
		_tick_militia_fire(v)
		v.update_capture(dt, player, enemy)


## The nearest of the two armies' regiments — the militia's target for firing
## and its threat for panic.
func _nearest_regiment(r: Regiment) -> Regiment:
	return player if r.pos.distance_to(player.pos) <= r.pos.distance_to(enemy.pos) else enemy


## The militia fires automatically at the nearer regiment in its range, like
## red does against the player.
func _tick_militia_fire(v: Village) -> void:
	var m := v.militia
	if m.is_destroyed() or m.routed:
		return
	var target := _nearest_regiment(m)
	var dist := m.pos.distance_to(target.pos)
	if dist > m.stats.max_range_m:
		return
	m.fire_volley(target, dist, rng)


## End condition (task 005, unchanged by task 007): a rout alone no longer
## ends the battle — a panicked regiment breaks away and returns to control.
## The battle ends when a regiment is destroyed, or when both regiments are
## routed at once (neither can fight: a draw).
func _check_end() -> void:
	if player.is_destroyed() and enemy.is_destroyed():
		over = true
		winner = Allegiance.NONE
	elif player.is_destroyed():
		over = true
		winner = Allegiance.ENEMY
	elif enemy.is_destroyed():
		over = true
		winner = Allegiance.PLAYER
	elif player.routed and enemy.routed:
		over = true
		winner = Allegiance.NONE


## Panic (task 007): a routed regiment flees away from the enemy at
## panic_speed_mps — no control, no firing, no regen. Panic ends, and control
## returns with panic_recover_morale, when the regiment is out of the enemy's
## shooting range or its panic_s timer runs out, whichever comes first.
func _tick_panic(dt: float) -> void:
	_tick_panic_one(player, enemy, dt)
	_tick_panic_one(enemy, player, dt)


func _tick_panic_one(r: Regiment, threat: Regiment, dt: float) -> void:
	if not r.routed:
		return
	var out_of_range := r.pos.distance_to(threat.pos) > threat.stats.max_range_m
	if out_of_range or r.panic_left_s <= Regiment.TIME_EPSILON_S:
		r.stop()
		r.routed = false
		r.morale = r.stats.panic_recover_morale
		return
	var away := r.pos - threat.pos
	if away.length() < 0.001:
		away = -r.facing
	r.facing = away.normalized()
	r.pos += away.normalized() * r.stats.panic_speed_mps * dt
