class_name Village
extends RefCounted
## A capturable point on the field (task 009): a position with a militia
## garrison. Rules only: no nodes, no rendering (sim/ rule).
##
## Capture (GAME_MECHANICS "Villages and economy", first version): the
## militia must be cleared (destroyed or routed) and one side's regiment must
## stand within capture_radius_m of the centre for capture_hold_s seconds.
## The timer pauses while the holder leaves the radius and resumes when it
## returns; a different side entering resets it to that side; both sides
## inside the radius is contested and nobody holds; a militia that recovers
## from rout resets the timer.

enum Owner { NEUTRAL, PLAYER, ENEMY }

## Not capturing for any side yet.
const NO_SIDE := -1

var pos: Vector2
var owner: Owner = Owner.NEUTRAL

## The garrison: a Regiment like any other (the unit of logic), with its own
## stats from data/. It does not respawn when the village changes owner
## (task 009 scope).
var militia: Regiment

## Capture values from data/ (game/data/capture_rules.tres).
var capture_radius_m: float = 20.0
var capture_hold_s: float = 10.0

## Capture state: which side is holding the centre and how long it must still
## hold. NO_SIDE means nobody is capturing — the timer is paused (or never
## started).
var holding_side: int = NO_SIDE
var hold_left_s: float = 0.0


static func make(p_pos: Vector2, p_militia_stats: UnitStats, \
		p_capture_radius_m: float, p_capture_hold_s: float) -> Village:
	var v := Village.new()
	v.pos = p_pos
	v.militia = Regiment.create(p_militia_stats, Vector2.RIGHT)
	v.capture_radius_m = p_capture_radius_m
	v.capture_hold_s = p_capture_hold_s
	return v


## The militia counts as cleared when it is destroyed or routed. A routed
## militia can recover (task 007 panic rules), and a recovered militia is no
## longer cleared — that resets any running capture timer.
func militia_cleared() -> bool:
	return militia.is_destroyed() or militia.routed


## Which side's regiment stands inside the capture radius: the side alone
## inside, or NO_SIDE when nobody is — including when both sides are inside
## (contested: nobody holds).
func holder(player: Regiment, enemy: Regiment) -> int:
	var player_in := player.pos.distance_to(pos) <= capture_radius_m
	var enemy_in := enemy.pos.distance_to(pos) <= capture_radius_m
	if player_in and enemy_in:
		return NO_SIDE
	if player_in:
		return Owner.PLAYER
	if enemy_in:
		return Owner.ENEMY
	return NO_SIDE


## Advances the capture hold by dt given both regiments' positions. Returns
## true when the village changed owner.
##
## Rules: no progress while the militia is not cleared (a recovery resets any
## running timer); the holder's timer counts down while it alone stands inside
## the radius; the timer pauses when the holder leaves; a different side
## entering resets it to that side; holding a village you already own does
## nothing.
func update_capture(dt: float, player: Regiment, enemy: Regiment) -> bool:
	var side := holder(player, enemy)
	if side != NO_SIDE and side == int(owner):
		# Holding a village you already own captures nothing.
		holding_side = NO_SIDE
		hold_left_s = 0.0
		return false
	if not militia_cleared():
		# Not cleared: no capture, and any running timer resets.
		holding_side = NO_SIDE
		hold_left_s = 0.0
		return false
	if side == NO_SIDE:
		# Nobody holds the centre (or both sides are in it): the timer pauses.
		return false
	if holding_side != side:
		# A fresh side, or a different side taking over, starts a full hold.
		holding_side = side
		hold_left_s = capture_hold_s
	hold_left_s -= dt
	if hold_left_s <= Regiment.TIME_EPSILON_S:
		if side == Owner.PLAYER:
			owner = Owner.PLAYER
		else:
			owner = Owner.ENEMY
		holding_side = NO_SIDE
		hold_left_s = 0.0
		return true
	return false
