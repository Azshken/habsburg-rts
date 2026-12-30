class_name UnitStats
extends Resource
## Regiment stats. Lives in data/ so sim logic never hard-codes numbers.
## Values from GAME_MECHANICS.md ("[Ours]" sections — untested starting values).

@export var starting_soldiers: int = 120
@export var max_range_m: float = 200.0
@export var reload_seconds: float = 15.0
## Morale (task 005). Maximum = morale_base + command_figure_morale per living
## command figure + kill_morale_bonus per kills_per_morale_bonus kills. Command
## figures (officer, drummer, flag bearer) start alive, counted on the regiment.
## Morale drains on hits (flank/rear multiply it), regenerates up to the
## maximum, routs at rout_morale; a rallied regiment returns with rally_morale.
@export var morale_base: float = 65.0
@export var starting_command_figures: int = 3
@export var command_figure_morale: float = 10.0
@export var kill_morale_bonus: float = 1.0
@export var kills_per_morale_bonus: int = 5
@export var morale_per_hit: float = 1.25
@export var flank_rear_morale_mult: float = 1.5
## An attack landing more than flank_rear_angle_deg off the target's facing
## (measured from the target toward the attacker) is flank or rear.
@export var flank_rear_angle_deg: float = 60.0
@export var morale_regen_per_s: float = 0.5
@export var rout_morale: float = 30.0
@export var rally_delay_s: float = 20.0
@export var rally_morale: float = 40.0
## Movement (task 001): march speed in meters/second and turning rate in deg/s.
## March speed 3.0 (playtest round 1, task 005): 1.5 took minutes to contact on
## the 300 m field; 3 m/s — top of historical double-quick pace — closes the
## 160 m start to charge range (~10 m) in ~25 s closing, ~50 s marching alone.
@export var march_speed_mps: float = 3.0
@export var turn_rate_deg_per_s: float = 10.0
## Formations (task 006). Changing formation takes formation_change_s; while a
## change is pending the regiment gets no formation bonus. Column multiplies the
## normal march speed. Stand-ground starts after the formation's idle time and
## reduces incoming morale loss by stand_ground_morale_reduction.
@export var formation_change_s: float = 4.0
@export var column_march_speed_multiplier: float = 1.5
@export var stand_ground_line_idle_s: float = 60.0
@export var stand_ground_square_idle_s: float = 5.0
@export var stand_ground_morale_reduction: float = 0.25
## Keyboard controls (task 004, revised after playtest 1): the small turn step
## Shift+Q/E aims (180°/8). Plain Q/E is always a smooth hold — no tap timing.
@export var aim_turn_step_deg: float = 22.5
## About-face (task 004, playtest 2): wind-up delay before the 180° turn,
## in seconds. The soldiers turn in place where they stand.
@export var about_face_delay_s: float = 1.0
